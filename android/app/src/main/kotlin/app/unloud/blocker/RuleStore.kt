// On-device state for the blocker: rules, focus, unlocks, counters. Never leaves the phone.
package app.unloud.blocker

import org.json.JSONObject
import java.time.LocalDate

/** Minimal key-value store so the logic is unit-testable without Android. */
interface KeyValue {
    fun getString(key: String): String?

    fun putString(
        key: String,
        value: String?,
    )
}

class RuleStore(
    private val kv: KeyValue,
    private val today: () -> LocalDate = { LocalDate.now() },
    private val nowMs: () -> Long = { System.currentTimeMillis() },
) {
    @Volatile private var cachedRulesJson: String? = null

    @Volatile private var cachedRules: Rules = Rules.EMPTY

    fun saveRulesJson(json: String) {
        kv.putString(K_RULES, json)
    }

    fun rulesJson(): String? = kv.getString(K_RULES)

    fun rules(): Rules {
        val json = kv.getString(K_RULES)
        if (json != cachedRulesJson) {
            cachedRules = runCatching { RulesJson.parse(json) }.getOrDefault(Rules.EMPTY)
            cachedRulesJson = json
        }
        return cachedRules
    }

    // ---- focus ----
    fun focus(): Focus? {
        val o = kv.getString(K_FOCUS)?.let { JSONObject(it) } ?: return null
        val f =
            Focus(
                endsAtMs = o.getLong("endsAtMs"),
                strict = o.optBoolean("strict"),
                label = o.optString("label"),
                minutes = o.optInt("minutes"),
            )
        return if (f.endsAtMs > nowMs()) f else null
    }

    /** The stored session even after it ended (to send "You were quiet for N minutes"). */
    fun lastFocusRaw(): Focus? =
        kv.getString(K_FOCUS)?.let {
            val o = JSONObject(it)
            Focus(o.getLong("endsAtMs"), o.optBoolean("strict"), o.optString("label"), o.optInt("minutes"))
        }

    fun startFocus(
        minutes: Int,
        strict: Boolean,
        label: String,
    ): Focus {
        val f = Focus(nowMs() + minutes * 60_000L, strict, label, minutes)
        kv.putString(
            K_FOCUS,
            JSONObject()
                .put("endsAtMs", f.endsAtMs)
                .put("strict", strict)
                .put("label", label)
                .put("minutes", minutes)
                .toString(),
        )
        return f
    }

    /** Refused while a strict session is running unless the session is over. */
    fun endFocus(force: Boolean): Boolean {
        val f = focus()
        if (f != null && f.strict && !force) return false
        kv.putString(K_FOCUS, null)
        return true
    }

    fun clearFocus() = kv.putString(K_FOCUS, null)

    // ---- unlocks ----
    fun unlockUntil(pkg: String): Long? {
        val o = kv.getString(K_UNLOCKS)?.let { JSONObject(it) } ?: return null
        val until = o.optLong(pkg, 0L)
        return if (until > nowMs()) until else null
    }

    fun unlocksUsedToday(): Int = dayCounters().optInt(C_UNLOCKS, 0)

    fun unlocksLeft(): Int = (rules().maxUnlocksPerDay - unlocksUsedToday()).coerceAtLeast(0)

    /**
     * Grants a temporary unlock when the rule engine allows it for [reason].
     * Returns the number of unlocks left, or null when refused.
     */
    fun grantUnlock(
        pkg: String,
        minutes: Int,
        reason: BlockReason,
    ): Int? {
        if (!RuleEngine.canUnlock(reason, rules(), focus(), unlocksUsedToday())) return null
        val o = kv.getString(K_UNLOCKS)?.let { JSONObject(it) } ?: JSONObject()
        o.put(pkg, nowMs() + minutes * 60_000L)
        kv.putString(K_UNLOCKS, o.toString())
        bump(C_UNLOCKS)
        return unlocksLeft()
    }

    // ---- daily counters ----
    fun blockedOpensToday(): Int = dayCounters().optInt(C_BLOCKED, 0)

    fun incrementBlockedOpens() = bump(C_BLOCKED)

    /** True the first time it is called for [pkg] today (5-minute warning). */
    fun markWarned(pkg: String): Boolean {
        val c = dayCounters()
        val key = "warned:$pkg"
        if (c.optBoolean(key)) return false
        c.put(key, true)
        kv.putString(K_DAY, c.toString())
        return true
    }

    /** Day counters reset at local midnight; the previous day's loud minutes go to the rollup. */
    fun rollOverIfNewDay(loudMinutesYesterday: () -> Int) {
        val c = kv.getString(K_DAY)?.let { JSONObject(it) } ?: return
        val date = c.optString("date")
        if (date == today().toString()) return
        val roll = kv.getString(K_ROLLUP)?.let { JSONObject(it) } ?: JSONObject()
        roll.put(
            date,
            JSONObject()
                .put("loudMin", loudMinutesYesterday())
                .put("blockedOpens", c.optInt(C_BLOCKED))
                .put("unlocks", c.optInt(C_UNLOCKS)),
        )
        // Keep about two months.
        val keys = roll.keys().asSequence().sorted().toList()
        keys.dropLast(62).forEach { roll.remove(it) }
        kv.putString(K_ROLLUP, roll.toString())
        kv.putString(K_DAY, null)
        kv.putString(K_UNLOCKS, null)
    }

    fun rollup(): JSONObject = kv.getString(K_ROLLUP)?.let { JSONObject(it) } ?: JSONObject()

    fun dayDate(): String? = kv.getString(K_DAY)?.let { JSONObject(it).optString("date") }

    private fun dayCounters(): JSONObject {
        val c = kv.getString(K_DAY)?.let { JSONObject(it) }
        return if (c != null && c.optString("date") == today().toString()) c else JSONObject().put("date", today().toString())
    }

    private fun bump(key: String) {
        val c = dayCounters()
        c.put(key, c.optInt(key, 0) + 1)
        kv.putString(K_DAY, c.toString())
    }

    companion object {
        const val PREFS = "unloud_rules"
        private const val K_RULES = "rules"
        private const val K_FOCUS = "focus"
        private const val K_UNLOCKS = "unlocks"
        private const val K_DAY = "day"
        private const val K_ROLLUP = "daily_rollup"
        private const val C_UNLOCKS = "unlocks"
        private const val C_BLOCKED = "blockedOpens"
    }
}
