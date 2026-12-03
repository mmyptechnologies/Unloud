package app.unloud.blocker

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate

class RuleStoreTest {
    private class MemKv : KeyValue {
        val map = HashMap<String, String>()

        override fun getString(key: String) = map[key]

        override fun putString(
            key: String,
            value: String?,
        ) {
            if (value == null) map.remove(key) else map[key] = value
        }
    }

    private var today = LocalDate.of(2026, 12, 3)
    private var now = 1_000_000_000L
    private val kv = MemKv()
    private val store = RuleStore(kv, { today }, { now })

    private val json =
        """
        {"loudApps":["ig","yt"],"limits":{"ig":45,"yt":30},
         "quietHours":[{"id":"bed","name":"Bedtime","start":"23:00","end":"07:00","days":[1,2,3,4,5,6,7],"enabled":true,"apps":"all"}],
         "strict":false,"maxUnlocksPerDay":3,"pro":true}
        """.trimIndent()

    @Test fun `parses the rules JSON from docs`() {
        store.saveRulesJson(json)
        val r = store.rules()
        assertEquals(setOf("ig", "yt"), r.loudApps)
        assertEquals(45, r.limitsMin["ig"])
        assertEquals(1, r.quietHours.size)
        assertNull("\"all\" means every loud app", r.quietHours[0].apps)
        assertTrue(r.pro)
    }

    @Test fun `bad JSON falls back to empty rules`() {
        store.saveRulesJson("{not json")
        assertEquals(Rules.EMPTY, store.rules())
    }

    @Test fun `three unlocks a day, then refused`() {
        store.saveRulesJson(json)
        assertEquals(2, store.grantUnlock("ig", 5, BlockReason.LIMIT))
        assertEquals(1, store.grantUnlock("ig", 5, BlockReason.LIMIT))
        assertEquals(0, store.grantUnlock("yt", 5, BlockReason.LIMIT))
        assertNull(store.grantUnlock("yt", 5, BlockReason.LIMIT))
        assertEquals(now + 5 * 60_000L, store.unlockUntil("yt"))
    }

    @Test fun `unlocks expire`() {
        store.saveRulesJson(json)
        store.grantUnlock("ig", 5, BlockReason.LIMIT)
        now += 5 * 60_000L
        assertNull(store.unlockUntil("ig"))
    }

    @Test fun `strict quiet hours refuse unlocks`() {
        store.saveRulesJson(json.replace("\"strict\":false", "\"strict\":true"))
        assertNull(store.grantUnlock("ig", 5, BlockReason.QUIET_HOURS))
        assertNotNull(store.grantUnlock("ig", 5, BlockReason.LIMIT))
    }

    @Test fun `counters reset at midnight and roll up`() {
        store.saveRulesJson(json)
        store.grantUnlock("ig", 5, BlockReason.LIMIT)
        store.incrementBlockedOpens()
        assertEquals(1, store.blockedOpensToday())
        today = today.plusDays(1)
        assertEquals(0, store.unlocksUsedToday())
        store.rollOverIfNewDay { 72 }
        assertEquals(72, store.rollup().getJSONObject("2026-12-03").getInt("loudMin"))
        assertEquals(1, store.rollup().getJSONObject("2026-12-03").getInt("blockedOpens"))
        assertNull(store.unlockUntil("ig"))
    }

    @Test fun `limit warning fires once per app per day`() {
        assertTrue(store.markWarned("ig"))
        assertFalse(store.markWarned("ig"))
        assertTrue(store.markWarned("yt"))
        today = today.plusDays(1)
        assertTrue(store.markWarned("ig"))
    }

    @Test fun `strict focus cannot be ended early unless forced`() {
        store.startFocus(50, strict = true, label = "Deep work")
        assertFalse(store.endFocus(force = false))
        assertNotNull(store.focus())
        assertTrue(store.endFocus(force = true))
        assertNull(store.focus())
    }

    @Test fun `relaxed focus ends and expires`() {
        store.startFocus(25, strict = false, label = "x")
        now += 25 * 60_000L
        assertNull(store.focus())
        assertEquals(25, store.lastFocusRaw()?.minutes)
        store.startFocus(25, strict = false, label = "x")
        assertTrue(store.endFocus(force = false))
    }
}
