// Reference skeleton (not compiled here — Claude Code must build & test it on device).
// Foreground service that watches the foreground app and shows the shield when RuleEngine says Block.
// Not included here: RuleStore (SharedPreferences JSON from docs/03: rules(), focus(), unlockUntil(pkg),
// incrementBlockedOpens(), markWarned(pkg), rollOverIfNewDay(date, usage)) — implement it with unit tests.
// PERF TODO: todayMinutes() re-reads events since midnight; cache per package and only process new events.
package app.unloud.blocker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import app.unloud.R
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

class UsageMonitorService : Service() {

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private var loop: Job? = null
    private lateinit var usage: UsageRepo
    private lateinit var store: RuleStore // SharedPreferences-backed; written by BlockerChannel.saveRules
    private var lastShieldPkg: String? = null
    private var lastShieldAt = 0L

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            when (i.action) {
                Intent.ACTION_SCREEN_OFF -> stopLoop()
                Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> startLoop()
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        usage = UsageRepo(this)
        store = RuleStore(this)
        ServiceCompat.startForeground(
            this,
            NOTIF_ID,
            buildNotification(),
            if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE else 0,
        )
        ContextCompat.registerReceiver(
            this,
            screenReceiver,
            IntentFilter().apply {
                addAction(Intent.ACTION_SCREEN_ON); addAction(Intent.ACTION_SCREEN_OFF); addAction(Intent.ACTION_USER_PRESENT)
            },
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        if ((getSystemService(POWER_SERVICE) as PowerManager).isInteractive) startLoop()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_STICKY
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        unregisterReceiver(screenReceiver)
        scope.cancel()
        super.onDestroy()
    }

    private fun startLoop() {
        if (loop?.isActive == true) return
        loop = scope.launch {
            while (isActive) {
                runCatching { tick() }
                delay(TICK_MS)
            }
        }
    }

    private fun stopLoop() { loop?.cancel(); loop = null }

    private fun tick() {
        val now = ZonedDateTime.now()
        store.rollOverIfNewDay(now.toLocalDate(), usage)
        val pkg = usage.currentForeground() ?: return
        if (pkg == packageName || pkg in usage.ignoredPackages) return

        val rules = store.rules()
        val decision = RuleEngine.decide(
            pkg = pkg,
            now = now,
            rules = rules,
            usedMinToday = usage.todayMinutes(pkg),
            unlockUntilMs = store.unlockUntil(pkg),
            focus = store.focus(),
        )
        if (decision is Decision.Block) showShield(pkg, decision) else maybeWarnLimit(pkg, rules)
    }

    private fun showShield(pkg: String, d: Decision.Block) {
        val nowMs = System.currentTimeMillis()
        if (ShieldState.isShowing || (pkg == lastShieldPkg && nowMs - lastShieldAt < 1500)) return
        lastShieldPkg = pkg; lastShieldAt = nowMs
        store.incrementBlockedOpens()
        ShieldState.set(pkg, d.reason, d.untilMs)
        startActivity(Intent(this, ShieldActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_NO_ANIMATION)
        })
        // If the OS refused the background launch (check logs on Android 14+), fall back to an overlay view.
    }

    private fun maybeWarnLimit(pkg: String, rules: Rules) {
        val limit = rules.limitsMin[pkg] ?: return
        val used = usage.todayMinutes(pkg)
        if (limit - used == 5 && store.markWarned(pkg)) {
            // notify: "<App>: 5 minutes left today."
        }
    }

    private fun buildNotification(): Notification {
        val nm = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(NotificationChannel(CHANNEL, "Keeping things quiet", NotificationManager.IMPORTANCE_LOW))
        }
        return NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_unloud) // from assets/android/ic_stat_unloud.svg
            .setContentTitle("Unloud is keeping things quiet")
            .setOngoing(true)
            .setSilent(true)
            .build()
    }

    companion object {
        const val NOTIF_ID = 42
        const val CHANNEL = "monitor"
        const val TICK_MS = 600L
    }
}

/** Reads UsageStats. All data stays on the device. */
class UsageRepo(private val ctx: Context) {
    private val usm = ctx.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    private var lastQueryMs = System.currentTimeMillis() - 10_000
    private var currentPkg: String? = null

    val ignoredPackages: Set<String> by lazy {
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val launcher = ctx.packageManager.resolveActivity(home, 0)?.activityInfo?.packageName
        setOfNotNull(launcher, "com.android.systemui", "com.android.settings")
    }

    /** Latest ACTIVITY_RESUMED package (constant value 1 == MOVE_TO_FOREGROUND on API < 29). */
    fun currentForeground(): String? {
        val now = System.currentTimeMillis()
        val events = usm.queryEvents(lastQueryMs - 2_000, now)
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            if (e.eventType == UsageEvents.Event.ACTIVITY_RESUMED) currentPkg = e.packageName
        }
        lastQueryMs = now
        return currentPkg
    }

    /** Foreground minutes today for [pkg]: pair RESUMED → PAUSED/STOPPED from local midnight. Cache in production. */
    fun todayMinutes(pkg: String): Int {
        val start = LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()
        val now = System.currentTimeMillis()
        val events = usm.queryEvents(start, now)
        val e = UsageEvents.Event()
        var openedAt = -1L
        var total = 0L
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            if (e.packageName != pkg) continue
            when (e.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> if (openedAt < 0) openedAt = e.timeStamp
                UsageEvents.Event.ACTIVITY_PAUSED, UsageEvents.Event.ACTIVITY_STOPPED ->
                    if (openedAt >= 0) { total += e.timeStamp - openedAt; openedAt = -1 }
            }
        }
        if (openedAt >= 0) total += now - openedAt
        return (total / 60_000).toInt()
    }
}

/** What the shield engine shows; read by BlockerChannel.shieldContext. */
object ShieldState {
    @Volatile var isShowing = false
    @Volatile var pkg: String? = null
    @Volatile var reason: BlockReason? = null
    @Volatile var untilMs: Long = 0
    fun set(p: String, r: BlockReason, until: Long) { pkg = p; reason = r; untilMs = until }
}
