// Pure rule engine: no Android imports, unit-tested in src/test.
package app.unloud.blocker

import java.time.LocalTime
import java.time.ZonedDateTime

enum class BlockReason(val wire: String) {
    FOCUS("focus"),
    QUIET_HOURS("quietHours"),
    LIMIT("limit"),
    ;

    companion object {
        fun fromWire(s: String?): BlockReason? = entries.firstOrNull { it.wire == s }
    }
}

sealed interface Decision {
    data object Allow : Decision

    data class Block(val reason: BlockReason, val untilMs: Long) : Decision
}

/** days: 1 = Monday … 7 = Sunday. apps: null = all loud apps. */
data class QuietWindow(
    val id: String,
    val name: String,
    val start: LocalTime,
    val end: LocalTime,
    val days: Set<Int>,
    val enabled: Boolean,
    val apps: Set<String>? = null,
)

data class Rules(
    val loudApps: Set<String>,
    val limitsMin: Map<String, Int>,
    val quietHours: List<QuietWindow>,
    val strict: Boolean,
    val maxUnlocksPerDay: Int = 3,
    val pro: Boolean,
) {
    companion object {
        val EMPTY = Rules(emptySet(), emptyMap(), emptyList(), strict = false, pro = false)
    }
}

data class Focus(val endsAtMs: Long, val strict: Boolean, val label: String, val minutes: Int = 0)

object RuleEngine {
    /** Order matters: see docs/01-product-spec.md "Blocking rules". */
    fun decide(
        pkg: String,
        now: ZonedDateTime,
        rules: Rules,
        usedMinToday: Int,
        unlockUntilMs: Long?,
        focus: Focus?,
    ): Decision {
        if (!rules.pro) return Decision.Allow // free mode: measure only
        if (pkg !in rules.loudApps) return Decision.Allow
        val nowMs = now.toInstant().toEpochMilli()
        if (unlockUntilMs != null && unlockUntilMs > nowMs) return Decision.Allow
        if (focus != null && focus.endsAtMs > nowMs) return Decision.Block(BlockReason.FOCUS, focus.endsAtMs)
        activeQuietWindowEnd(pkg, now, rules)?.let { return Decision.Block(BlockReason.QUIET_HOURS, it) }
        val limit = rules.limitsMin[pkg]
        if (limit != null && usedMinToday >= limit) return Decision.Block(BlockReason.LIMIT, nextMidnightMs(now))
        return Decision.Allow
    }

    /** Whether the pause screen may offer "Open anyway". */
    fun canUnlock(
        reason: BlockReason,
        rules: Rules,
        focus: Focus?,
        unlocksUsedToday: Int,
    ): Boolean {
        if (unlocksUsedToday >= rules.maxUnlocksPerDay) return false
        val strictNow =
            when (reason) {
                BlockReason.FOCUS -> focus?.strict == true || rules.strict
                BlockReason.QUIET_HOURS -> rules.strict
                BlockReason.LIMIT -> false
            }
        return !strictNow
    }

    /** End of the quiet window covering [now] for [pkg], or null. Handles windows that cross midnight. */
    fun activeQuietWindowEnd(
        pkg: String,
        now: ZonedDateTime,
        rules: Rules,
    ): Long? {
        var best: Long? = null
        for (w in rules.quietHours) {
            if (!w.enabled) continue
            if (w.apps != null && pkg !in w.apps) continue
            // A window belongs to the weekday it STARTS on; check today's and yesterday's.
            for (offset in longArrayOf(0L, -1L)) {
                val day = now.toLocalDate().plusDays(offset)
                if (day.dayOfWeek.value !in w.days) continue
                val start = day.atTime(w.start).atZone(now.zone)
                var end = day.atTime(w.end).atZone(now.zone)
                if (!w.end.isAfter(w.start)) end = end.plusDays(1) // e.g. 23:00–07:00
                if (!now.isBefore(start) && now.isBefore(end)) {
                    val endMs = end.toInstant().toEpochMilli()
                    // Overlapping windows: stay quiet until the last one ends.
                    if (best == null || endMs > best) best = endMs
                }
            }
        }
        return best
    }

    fun nextMidnightMs(now: ZonedDateTime): Long =
        now.toLocalDate().plusDays(1).atStartOfDay(now.zone).toInstant().toEpochMilli()
}
