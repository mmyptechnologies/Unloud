// Pure helpers for turning usage events into minutes and intervals. Unit-tested.
package app.unloud.blocker

/** A simplified usage event: [type] is RESUMED or PAUSED (PAUSED/STOPPED both close an interval). */
data class AppEvent(val pkg: String, val timeMs: Long, val type: Type) {
    enum class Type { RESUMED, PAUSED }
}

data class Interval(val pkg: String, val startMs: Long, val endMs: Long) {
    val durationMs get() = endMs - startMs
}

object UsageMath {
    /**
     * Pairs RESUMED → next PAUSED per package, clipped to [fromMs, nowMs]. An app still open at [nowMs]
     * counts up to now. A PAUSED with no RESUMED (app opened before [fromMs]) counts from [fromMs].
     */
    fun intervals(
        events: List<AppEvent>,
        fromMs: Long,
        nowMs: Long,
    ): List<Interval> {
        val open = HashMap<String, Long>()
        val seen = HashSet<String>()
        val out = ArrayList<Interval>()
        for (e in events.sortedBy { it.timeMs }) {
            when (e.type) {
                AppEvent.Type.RESUMED -> {
                    if (e.pkg !in open) open[e.pkg] = maxOf(e.timeMs, fromMs)
                }
                AppEvent.Type.PAUSED -> {
                    val start = open.remove(e.pkg) ?: if (e.pkg !in seen) fromMs else null
                    if (start != null && e.timeMs > start) out += Interval(e.pkg, start, minOf(e.timeMs, nowMs))
                }
            }
            seen += e.pkg
        }
        for ((pkg, start) in open) if (nowMs > start) out += Interval(pkg, start, nowMs)
        return out.sortedBy { it.startMs }
    }

    fun minutesByApp(intervals: List<Interval>): Map<String, Int> =
        intervals.groupBy { it.pkg }.mapValues { (_, v) -> (v.sumOf { it.durationMs } / 60_000).toInt() }

    /** Merges same-app intervals separated by less than [gapMs] (noise score input). */
    fun merge(
        intervals: List<Interval>,
        gapMs: Long = 30_000,
    ): List<Interval> {
        val out = ArrayList<Interval>()
        for ((_, list) in intervals.groupBy { it.pkg }) {
            var cur: Interval? = null
            for (i in list.sortedBy { it.startMs }) {
                cur =
                    when {
                        cur == null -> i
                        i.startMs - cur.endMs < gapMs -> cur.copy(endMs = maxOf(cur.endMs, i.endMs))
                        else -> {
                            out += cur
                            i
                        }
                    }
            }
            cur?.let { out += it }
        }
        return out.sortedBy { it.startMs }
    }
}
