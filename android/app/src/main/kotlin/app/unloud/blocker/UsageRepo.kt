// Reads UsageStats. All data stays on the device.
package app.unloud.blocker

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import java.time.LocalDate
import java.time.ZoneId

class UsageRepo(private val ctx: Context) {
    private val usm = ctx.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    private var lastQueryMs = System.currentTimeMillis() - 10_000
    private var currentPkg: String? = null

    // Today's events, cached and extended each tick (only new events are read).
    private var cacheDay: LocalDate? = null
    private var cacheUntilMs = 0L
    private val cacheEvents = ArrayList<AppEvent>()
    private var cachePickups = 0

    val ignoredPackages: Set<String> by lazy {
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val launcher = ctx.packageManager.resolveActivity(home, PackageManager.MATCH_DEFAULT_ONLY)?.activityInfo?.packageName
        setOfNotNull(
            launcher,
            ctx.packageName,
            "android",
            "com.android.systemui",
            "com.android.settings",
            "com.google.android.permissioncontroller",
            "com.android.permissioncontroller",
            "com.android.dialer",
            "com.google.android.dialer",
            "com.android.phone",
            "com.android.emergency",
        )
    }

    /** Latest resumed package since the last call (MOVE_TO_FOREGROUND has the same value on API < 29). */
    fun currentForeground(): String? {
        val now = System.currentTimeMillis()
        val events = usm.queryEvents(lastQueryMs - 2_000, now)
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            if (e.eventType == RESUMED) currentPkg = e.packageName
        }
        lastQueryMs = now
        return currentPkg
    }

    @Synchronized
    private fun refreshToday() {
        val zone = ZoneId.systemDefault()
        val today = LocalDate.now(zone)
        val now = System.currentTimeMillis()
        if (cacheDay != today) {
            cacheDay = today
            cacheUntilMs = today.atStartOfDay(zone).toInstant().toEpochMilli()
            cacheEvents.clear()
            cachePickups = 0
        }
        val events = usm.queryEvents(cacheUntilMs, now)
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            when (e.eventType) {
                RESUMED -> cacheEvents += AppEvent(e.packageName, e.timeStamp, AppEvent.Type.RESUMED)
                PAUSED, STOPPED -> cacheEvents += AppEvent(e.packageName, e.timeStamp, AppEvent.Type.PAUSED)
                KEYGUARD_HIDDEN -> cachePickups++
            }
        }
        cacheUntilMs = now
    }

    private fun startOfToday(): Long = LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()

    @Synchronized
    fun todayIntervals(): List<Interval> {
        refreshToday()
        return UsageMath.intervals(cacheEvents, startOfToday(), System.currentTimeMillis())
    }

    fun todayMinutes(pkg: String): Int = UsageMath.minutesByApp(todayIntervals().filter { it.pkg == pkg })[pkg] ?: 0

    @Synchronized
    fun pickupsToday(): Int {
        refreshToday()
        return cachePickups
    }

    /** Loud minutes for each of the last [days] days, oldest first, read from UsageStats. */
    fun dailyLoudMinutes(
        days: Int,
        loud: Set<String>,
    ): List<Pair<LocalDate, Int>> {
        val zone = ZoneId.systemDefault()
        val today = LocalDate.now(zone)
        return (days - 1 downTo 0).map { back ->
            val day = today.minusDays(back.toLong())
            val from = day.atStartOfDay(zone).toInstant().toEpochMilli()
            val to = minOf(day.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli(), System.currentTimeMillis())
            val list = ArrayList<AppEvent>()
            val events = usm.queryEvents(from, to)
            val e = UsageEvents.Event()
            while (events.hasNextEvent()) {
                events.getNextEvent(e)
                if (e.packageName !in loud) continue
                when (e.eventType) {
                    RESUMED -> list += AppEvent(e.packageName, e.timeStamp, AppEvent.Type.RESUMED)
                    PAUSED, STOPPED -> list += AppEvent(e.packageName, e.timeStamp, AppEvent.Type.PAUSED)
                }
            }
            day to UsageMath.minutesByApp(UsageMath.intervals(list, from, to)).values.sum()
        }
    }

    /** Apps with a launcher icon, with their average daily foreground minutes over [days] days. */
    fun launchableApps(days: Int): List<Map<String, Any>> {
        val pm = ctx.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val activities = pm.queryIntentActivities(intent, 0)
        val now = System.currentTimeMillis()
        val stats = usm.queryAndAggregateUsageStats(now - days * 86_400_000L, now)
        return activities
            .map { it.activityInfo.packageName to it.loadLabel(pm).toString() }
            .distinctBy { it.first }
            .filter { it.first != ctx.packageName }
            .map { (pkg, label) ->
                val ms = stats[pkg]?.totalTimeInForeground ?: 0L
                mapOf("package" to pkg, "label" to label, "avgMinutesPerDay" to (ms / 60_000L / days).toInt())
            }.sortedByDescending { it["avgMinutesPerDay"] as Int }
    }

    companion object {
        private const val RESUMED = 1 // ACTIVITY_RESUMED / MOVE_TO_FOREGROUND
        private const val PAUSED = 2 // ACTIVITY_PAUSED / MOVE_TO_BACKGROUND
        private val STOPPED = if (Build.VERSION.SDK_INT >= 29) UsageEvents.Event.ACTIVITY_STOPPED else -1
        private val KEYGUARD_HIDDEN = if (Build.VERSION.SDK_INT >= 28) UsageEvents.Event.KEYGUARD_HIDDEN else -1
    }
}
