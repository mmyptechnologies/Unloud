package app.unloud.blocker

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime

class RuleEngineTest {
    private val ist = ZoneId.of("Asia/Kolkata")
    private val ny = ZoneId.of("America/New_York")
    private val ig = "com.instagram.android"
    private val yt = "com.google.android.youtube"
    private val bedtime = QuietWindow("bed", "Bedtime", LocalTime.of(23, 0), LocalTime.of(7, 0), (1..7).toSet(), true)
    private val mornings = QuietWindow("am", "Mornings", LocalTime.of(7, 0), LocalTime.of(9, 0), (1..6).toSet(), true)
    private val work = QuietWindow("work", "Work", LocalTime.of(10, 0), LocalTime.of(13, 0), (1..5).toSet(), false)
    private val rules =
        Rules(
            loudApps = setOf(ig, yt),
            limitsMin = mapOf(ig to 45, yt to 30),
            quietHours = listOf(bedtime, mornings, work),
            strict = true,
            pro = true,
        )

    // Thursday 3 Dec 2026
    private fun at(
        h: Int,
        m: Int = 0,
        day: Int = 3,
        zone: ZoneId = ist,
    ) = ZonedDateTime.of(2026, 12, day, h, m, 0, 0, zone)

    private fun ms(z: ZonedDateTime) = z.toInstant().toEpochMilli()

    private fun decide(
        now: ZonedDateTime,
        used: Int = 0,
        unlock: Long? = null,
        focus: Focus? = null,
        r: Rules = rules,
        pkg: String = ig,
    ) = RuleEngine.decide(pkg, now, r, used, unlock, focus)

    @Test fun `not a loud app is allowed`() = assertEquals(Decision.Allow, decide(at(23, 30), 999, pkg = "com.whatsapp"))

    @Test fun `free users are never blocked`() = assertEquals(Decision.Allow, decide(at(23, 30), 999, r = rules.copy(pro = false)))

    @Test fun `daytime under the limit is allowed`() = assertEquals(Decision.Allow, decide(at(15, 0), used = 44))

    @Test fun `quiet hours before midnight end next morning`() {
        val d = decide(at(23, 30)) as Decision.Block
        assertEquals(BlockReason.QUIET_HOURS, d.reason)
        assertEquals(ms(at(7, 0, day = 4)), d.untilMs)
    }

    @Test fun `quiet hours after midnight belong to the previous day's window`() {
        val d = decide(at(6, 59)) as Decision.Block
        assertEquals(BlockReason.QUIET_HOURS, d.reason)
        assertEquals(ms(at(7, 0)), d.untilMs)
    }

    @Test fun `window start is inclusive and end is exclusive`() {
        assertTrue(decide(at(23, 0)) is Decision.Block)
        // 9:00 on a weekday: mornings has just ended, bedtime long over.
        assertEquals(Decision.Allow, decide(at(9, 0)))
    }

    @Test fun `back-to-back windows stay quiet until the later end`() {
        // 7:00 Thursday: bedtime (Wed 23:00–Thu 07:00) has ended, mornings (7–9) starts.
        val d = decide(at(7, 0)) as Decision.Block
        assertEquals(ms(at(9, 0)), d.untilMs)
    }

    @Test fun `overlapping windows report the latest end`() {
        val late = QuietWindow("x", "X", LocalTime.of(6, 0), LocalTime.of(10, 0), (1..7).toSet(), true)
        val d = decide(at(6, 30), r = rules.copy(quietHours = listOf(bedtime, late))) as Decision.Block
        assertEquals(ms(at(10, 0)), d.untilMs)
    }

    @Test fun `disabled windows are ignored`() = assertEquals(Decision.Allow, decide(at(11, 0)))

    @Test fun `windows only apply on their days`() {
        // Sunday 6 Dec, 8:00: mornings is Mon–Sat only.
        assertEquals(Decision.Allow, decide(at(8, 0, day = 6)))
        // Monday 7 Dec, 8:00
        assertTrue(decide(at(8, 0, day = 7)) is Decision.Block)
    }

    @Test fun `overnight window belongs to the day it starts on`() {
        val friNight = QuietWindow("f", "Fri", LocalTime.of(22, 0), LocalTime.of(2, 0), setOf(5), true)
        val r = rules.copy(quietHours = listOf(friNight))
        // Saturday 5 Dec 01:00 is inside Friday's window.
        assertTrue(decide(at(1, 0, day = 5), r = r) is Decision.Block)
        // Friday 4 Dec 01:00 belongs to Thursday's (absent) window.
        assertEquals(Decision.Allow, decide(at(1, 0, day = 4), r = r))
    }

    @Test fun `per-window app list limits which apps it blocks`() {
        val onlyYt = bedtime.copy(apps = setOf(yt))
        val r = rules.copy(quietHours = listOf(onlyYt))
        assertEquals(Decision.Allow, decide(at(23, 30), r = r))
        assertTrue(decide(at(23, 30), r = r, pkg = yt) is Decision.Block)
    }

    @Test fun `limit reached blocks until midnight`() {
        val d = decide(at(15, 0), used = 45) as Decision.Block
        assertEquals(BlockReason.LIMIT, d.reason)
        assertEquals(ms(at(0, 0, day = 4)), d.untilMs)
    }

    @Test fun `no limit means no limit block`() =
        assertEquals(Decision.Allow, decide(at(15, 0), used = 999, r = rules.copy(limitsMin = emptyMap())))

    @Test fun `active unlock wins over limit and relaxed quiet hours`() {
        assertEquals(Decision.Allow, decide(at(15, 0), used = 45, unlock = ms(at(15, 10))))
        assertEquals(Decision.Allow, decide(at(23, 30), unlock = ms(at(23, 35)), r = rules.copy(strict = false)))
    }

    @Test fun `unlock does not carry into strict quiet hours`() {
        // Unlocked at 22:50 for a daily limit; strict bedtime starts at 23:00.
        val d = decide(at(23, 5), used = 45, unlock = ms(at(23, 20))) as Decision.Block
        assertEquals(BlockReason.QUIET_HOURS, d.reason)
    }

    @Test fun `unlock does not carry into a strict focus session`() {
        val focus = Focus(ms(at(16, 0)), strict = true, label = "x")
        val d = decide(at(15, 0), unlock = ms(at(15, 5)), focus = focus, r = rules.copy(strict = false)) as Decision.Block
        assertEquals(BlockReason.FOCUS, d.reason)
    }

    @Test fun `expired unlock no longer allows`() = assertTrue(decide(at(15, 0), used = 45, unlock = ms(at(14, 59))) is Decision.Block)

    @Test fun `focus beats quiet hours and limits`() {
        val focus = Focus(ms(at(16, 0)), strict = true, label = "Deep work")
        val d = decide(at(15, 0), used = 45, focus = focus) as Decision.Block
        assertEquals(BlockReason.FOCUS, d.reason)
        assertEquals(ms(at(16, 0)), d.untilMs)
    }

    @Test fun `ended focus does not block`() =
        assertEquals(Decision.Allow, decide(at(15, 0), focus = Focus(ms(at(14, 0)), false, "x")))

    @Test fun `unlock wins over focus`() {
        val focus = Focus(ms(at(16, 0)), strict = false, label = "x")
        assertEquals(Decision.Allow, decide(at(15, 0), unlock = ms(at(15, 5)), focus = focus, r = rules.copy(strict = false)))
    }

    @Test fun `strict mode disables unlocks in quiet hours but not for limits`() {
        assertFalse(RuleEngine.canUnlock(BlockReason.QUIET_HOURS, rules, null, 0))
        assertTrue(RuleEngine.canUnlock(BlockReason.LIMIT, rules, null, 0))
        assertFalse(RuleEngine.canUnlock(BlockReason.LIMIT, rules, null, 3))
    }

    @Test fun `focus unlocks follow the session's strict flag or strict mode`() {
        val relaxed = rules.copy(strict = false)
        assertTrue(RuleEngine.canUnlock(BlockReason.FOCUS, relaxed, Focus(0, false, ""), 0))
        assertFalse(RuleEngine.canUnlock(BlockReason.FOCUS, relaxed, Focus(0, true, ""), 0))
        assertFalse(RuleEngine.canUnlock(BlockReason.FOCUS, rules, Focus(0, false, ""), 0))
    }

    @Test fun `DST zone keeps wall-clock window ends`() {
        // New York, Sun 8 Mar 2026: clocks jump 2:00 → 3:00. Bedtime from Sat 23:00 ends Sun 07:00 local.
        val now = ZonedDateTime.of(2026, 3, 8, 1, 30, 0, 0, ny)
        val d = RuleEngine.decide(ig, now, rules, 0, null, null) as Decision.Block
        assertEquals(ZonedDateTime.of(2026, 3, 8, 7, 0, 0, 0, ny).toInstant().toEpochMilli(), d.untilMs)
        assertNull(RuleEngine.activeQuietWindowEnd(ig, ZonedDateTime.of(2026, 3, 8, 7, 0, 0, 0, ny), rules.copy(quietHours = listOf(bedtime))))
    }

    @Test fun `next midnight in a DST zone`() {
        // Sat 31 Oct 2026 → Sun 1 Nov (DST ends at 2:00 on 1 Nov), midnight is still 00:00 local.
        val now = ZonedDateTime.of(2026, 10, 31, 22, 0, 0, 0, ny)
        assertEquals(ZonedDateTime.of(2026, 11, 1, 0, 0, 0, 0, ny).toInstant().toEpochMilli(), RuleEngine.nextMidnightMs(now))
    }
}
