// Reference JVM tests (android/app/src/test/kotlin/app/unloud/blocker/RuleEngineTest.kt)
package app.unloud.blocker

import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class RuleEngineTest {
    private val ist = ZoneId.of("Asia/Kolkata")
    private val ig = "com.instagram.android"
    private val bedtime = QuietWindow("bed", "Bedtime", LocalTime.of(23, 0), LocalTime.of(7, 0), (1..7).toSet(), true)
    private val rules = Rules(
        loudApps = setOf(ig),
        limitsMin = mapOf(ig to 45),
        quietHours = listOf(bedtime),
        strict = true,
        pro = true,
    )

    // Thursday 3 Dec 2026
    private fun at(h: Int, m: Int = 0, day: Int = 3) = ZonedDateTime.of(2026, 12, day, h, m, 0, 0, ist)

    @Test fun `not a loud app is allowed`() =
        assertEquals(Decision.Allow, RuleEngine.decide("com.whatsapp", at(23, 30), rules, 999, null, null))

    @Test fun `free users are never blocked`() =
        assertEquals(Decision.Allow, RuleEngine.decide(ig, at(23, 30), rules.copy(pro = false), 999, null, null))

    @Test fun `quiet hours before midnight end next morning`() {
        val d = RuleEngine.decide(ig, at(23, 30), rules, 0, null, null) as Decision.Block
        assertEquals(BlockReason.QUIET_HOURS, d.reason)
        assertEquals(at(7, 0, day = 4).toInstant().toEpochMilli(), d.untilMs)
    }

    @Test fun `quiet hours after midnight belong to the previous day's window`() {
        val d = RuleEngine.decide(ig, at(6, 59), rules, 0, null, null) as Decision.Block
        assertEquals(BlockReason.QUIET_HOURS, d.reason)
    }

    @Test fun `limit reached blocks until midnight`() {
        val d = RuleEngine.decide(ig, at(15, 0), rules, 45, null, null) as Decision.Block
        assertEquals(BlockReason.LIMIT, d.reason)
        assertEquals(at(0, 0, day = 4).toInstant().toEpochMilli(), d.untilMs)
    }

    @Test fun `active unlock wins over limit`() {
        val until = at(15, 10).toInstant().toEpochMilli()
        assertEquals(Decision.Allow, RuleEngine.decide(ig, at(15, 0), rules, 45, until, null))
    }

    @Test fun `focus beats everything except unlocks`() {
        val focus = Focus(at(16, 0).toInstant().toEpochMilli(), strict = true, label = "Deep work")
        val d = RuleEngine.decide(ig, at(15, 0), rules, 0, null, focus) as Decision.Block
        assertEquals(BlockReason.FOCUS, d.reason)
    }

    @Test fun `strict mode disables unlocks in quiet hours but not for limits`() {
        assertFalse(RuleEngine.canUnlock(BlockReason.QUIET_HOURS, rules, null, 0))
        assertTrue(RuleEngine.canUnlock(BlockReason.LIMIT, rules, null, 0))
        assertFalse(RuleEngine.canUnlock(BlockReason.LIMIT, rules, null, 3))
    }
}
