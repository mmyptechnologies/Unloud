// Foreground service: watches the foreground app while the screen is on and shows the pause
// screen when RuleEngine says Block. No network, no wake locks.
package app.unloud.blocker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import app.unloud.MainActivity
import app.unloud.R
import java.time.ZonedDateTime

class UsageMonitorService : Service() {
    private lateinit var thread: HandlerThread
    private lateinit var handler: Handler
    private lateinit var usage: UsageRepo
    private lateinit var store: RuleStore
    private var running = false
    private var lastShieldPkg: String? = null
    private var lastShieldAt = 0L
    private var lastFocusEndsAt = 0L
    private val mainHandler = Handler(android.os.Looper.getMainLooper())

    private val screenReceiver =
        object : BroadcastReceiver() {
            override fun onReceive(
                c: Context,
                i: Intent,
            ) {
                when (i.action) {
                    Intent.ACTION_SCREEN_OFF -> stopLoop()
                    Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> startLoop()
                }
            }
        }

    private val tickRunnable =
        object : Runnable {
            override fun run() {
                if (!running) return
                runCatching { tick() }
                handler.postDelayed(this, TICK_MS)
            }
        }

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        usage = UsageRepo(this)
        store = RuleStore(this)
        createChannels()
        ServiceCompat.startForeground(
            this,
            NOTIF_ID,
            monitorNotification(),
            if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE else 0,
        )
        // Defer the second Dart isolate until after process startup. Queue it
        // before the first possible overlay request on the same main looper.
        mainHandler.post { (application as app.unloud.UnloudApp).shieldEngine() }
        thread = HandlerThread("unloud-monitor").apply { start() }
        handler = Handler(thread.looper)
        ContextCompat.registerReceiver(
            this,
            screenReceiver,
            IntentFilter().apply {
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_USER_PRESENT)
            },
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        if ((getSystemService(POWER_SERVICE) as PowerManager).isInteractive) startLoop()
    }

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int,
    ): Int {
        handler.post { updateFocusNotification() }
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        isRunning = false
        ShieldOverlay.hide(this)
        stopLoop()
        unregisterReceiver(screenReceiver)
        thread.quitSafely()
        super.onDestroy()
    }

    private fun startLoop() {
        if (running) return
        running = true
        handler.post(tickRunnable)
    }

    private fun stopLoop() {
        running = false
        handler.removeCallbacks(tickRunnable)
    }

    private fun tick() {
        val now = ZonedDateTime.now()
        store.rollOverIfNewDay { 0 } // yesterday's loud minutes are re-read from UsageStats by dailyTotals
        checkFocusEnded()
        if (!Permissions.usageAccess(this)) return
        val pkg = usage.currentForeground() ?: return
        ShieldState.lastSeenPkg = pkg
        ShieldState.lastSeenAt = System.currentTimeMillis()
        // The overlay sits over whatever is open: drop it once the user has
        // gone somewhere else (home button, recents, another app).
        if (ShieldOverlay.isShowing && pkg != ShieldState.pkg) {
            ShieldOverlay.hide(this)
        }
        // Go quiet ended, quiet hours finished, or an unlock started while the
        // pause screen was up: close it so the app is usable again.
        if ((ShieldOverlay.isShowing || ShieldState.activity != null) && !ShieldCheck.stillBlocked(this)) {
            mainHandler.post { ShieldActivity.dismiss(this) }
        }
        if (pkg in usage.ignoredPackages) return

        val rules = store.rules()
        val used = if (pkg in rules.loudApps) usage.todayMinutes(pkg) else 0
        val decision =
            RuleEngine.decide(
                pkg = pkg,
                now = now,
                rules = rules,
                usedMinToday = used,
                unlockUntilMs = store.unlockUntil(pkg),
                focus = store.focus(),
            )
        if (decision is Decision.Block) showShield(pkg, decision) else maybeWarnLimit(pkg, rules, used)
    }

    private fun showShield(
        pkg: String,
        d: Decision.Block,
    ) {
        val nowMs = System.currentTimeMillis()
        if (ShieldState.isShowing) return
        if (pkg == lastShieldPkg && nowMs - lastShieldAt < 1500) return
        lastShieldPkg = pkg
        lastShieldAt = nowMs
        store.incrementBlockedOpens()
        ShieldState.set(pkg, labelOf(pkg), d.reason, d.untilMs)
        ShieldState.lastBlockAt = nowMs
        ShieldState.lastShownVia = null
        try {
            startActivity(
                Intent(this, ShieldActivity::class.java).addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_NO_ANIMATION,
                ),
            )
        } catch (e: Exception) {
            ShieldState.lastError = e.javaClass.simpleName + ": " + e.message
        }
        // If the phone silently refused to open the screen from the
        // background, fall back to the overlay window.
        mainHandler.postDelayed({
            if (!ShieldState.isShowing && ShieldState.activity == null && ShieldState.pkg == pkg) {
                if (ShieldOverlay.show(this)) {
                    ShieldState.isShowing = true
                    ShieldState.lastShownVia = "overlay"
                } else {
                    ShieldState.lastShownVia = "failed"
                }
            }
        }, OVERLAY_FALLBACK_MS)
    }

    private fun labelOf(pkg: String): String =
        runCatching {
            packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
        }.getOrDefault(pkg)

    private fun maybeWarnLimit(
        pkg: String,
        rules: Rules,
        used: Int,
    ) {
        if (!rules.pro) return
        val limit = rules.limitsMin[pkg] ?: return
        if (limit - used in 1..5 && store.markWarned(pkg)) {
            notify(
                // floorMod: hashCode can be negative, and a negative id could replace
                // the ongoing notification (42) or the focus one (43).
                WARN_ID + Math.floorMod(pkg.hashCode(), 1000),
                getString(R.string.limit_warning, labelOf(pkg), limit - used),
            )
        }
    }

    private fun checkFocusEnded() {
        val f = store.lastFocusRaw() ?: return
        if (f.endsAtMs > System.currentTimeMillis()) return
        if (lastFocusEndsAt == f.endsAtMs) return
        lastFocusEndsAt = f.endsAtMs
        store.clearFocus()
        mainHandler.post { ShieldActivity.dismiss(this) }
        updateFocusNotification()
        notify(FOCUS_DONE_ID, getString(R.string.focus_done, f.minutes))
        BlockerEvents.emit("focusEnded", mapOf("completed" to true, "minutes" to f.minutes))
    }

    /** The ongoing notification shows a countdown while a focus session runs. */
    private fun updateFocusNotification() {
        getSystemService(NotificationManager::class.java).notify(NOTIF_ID, monitorNotification())
    }

    private fun monitorNotification(): Notification {
        val focus = if (::store.isInitialized) store.focus() else null
        val open =
            PendingIntent.getActivity(
                this,
                0,
                Intent(this, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE,
            )
        val b =
            NotificationCompat.Builder(this, CHANNEL_MONITOR)
                .setSmallIcon(R.drawable.ic_stat_unloud)
                .setContentIntent(open)
                .setOngoing(true)
                .setSilent(true)
                .setShowWhen(false)
        if (focus != null) {
            b.setContentTitle(focus.label.ifBlank { getString(R.string.focus_default_label) })
                .setContentText(getString(R.string.focus_running))
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
                .setWhen(focus.endsAtMs)
                .setShowWhen(true)
        } else {
            b.setContentTitle(getString(R.string.monitor_title))
        }
        return b.build()
    }

    private fun notify(
        id: Int,
        text: String,
    ) {
        if (!Permissions.notifications(this)) return
        val n =
            NotificationCompat.Builder(this, CHANNEL_ALERTS)
                .setSmallIcon(R.drawable.ic_stat_unloud)
                .setContentText(text)
                .setStyle(NotificationCompat.BigTextStyle().bigText(text))
                .setAutoCancel(true)
                .build()
        getSystemService(NotificationManager::class.java).notify(id, n)
    }

    private fun createChannels() {
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_MONITOR, getString(R.string.channel_monitor), NotificationManager.IMPORTANCE_LOW),
        )
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_ALERTS, getString(R.string.channel_alerts), NotificationManager.IMPORTANCE_DEFAULT),
        )
    }

    companion object {
        const val NOTIF_ID = 42
        const val FOCUS_DONE_ID = 43
        const val WARN_ID = 1000
        const val CHANNEL_MONITOR = "monitor"
        const val CHANNEL_ALERTS = "alerts"
        const val TICK_MS = 600L
        const val OVERLAY_FALLBACK_MS = 900L

        @Volatile var isRunning = false

        fun start(ctx: Context) {
            try {
                ContextCompat.startForegroundService(ctx, Intent(ctx, UsageMonitorService::class.java))
            } catch (e: Exception) {
                // e.g. ForegroundServiceStartNotAllowedException: shown on Blocking check.
                ShieldState.lastError = e.javaClass.simpleName + ": " + e.message
            }
        }

        fun stop(ctx: Context) {
            ctx.stopService(Intent(ctx, UsageMonitorService::class.java))
        }

        /** Refreshes the notification (focus started/ended) if the service is up. */
        fun refresh(ctx: Context) {
            if (isRunning) start(ctx)
        }
    }
}
