// MethodChannel "app.unloud/blocker" and EventChannel "app.unloud/blocker/events"
// (API table in docs/03-architecture.md).
package app.unloud.channel

import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import app.unloud.blocker.Autostart
import app.unloud.blocker.BlockReason
import app.unloud.blocker.BlockerEvents
import app.unloud.blocker.Permissions
import app.unloud.blocker.RuleEngine
import app.unloud.blocker.RuleStore
import app.unloud.blocker.ShieldActivity
import app.unloud.blocker.ShieldCheck
import app.unloud.blocker.ShieldState
import app.unloud.blocker.UsageMath
import app.unloud.blocker.UsageMonitorService
import app.unloud.blocker.UsageRepo
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class BlockerChannel private constructor(private val ctx: Context) : MethodChannel.MethodCallHandler {
    private val store = RuleStore(ctx)
    private val usage by lazy { UsageRepo(ctx) }
    private val main = Handler(Looper.getMainLooper())

    override fun onMethodCall(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        // UsageStats queries can take tens of ms: keep them off the UI thread.
        io.execute {
            try {
                val value = handle(call)
                main.post { result.success(value) }
            } catch (e: NotImplementedError) {
                main.post { result.notImplemented() }
            } catch (e: Exception) {
                main.post { result.error("blocker", e.message, null) }
            }
        }
    }

    private fun handle(call: MethodCall): Any? =
        when (call.method) {
            "permissions" -> Permissions.all(ctx) + ("serviceRunning" to UsageMonitorService.isRunning)
            "openSettings" -> {
                ctx.startActivity(Permissions.settingsIntent(ctx, call.argument<String>("which") ?: "appDetails"))
                null
            }
            "launchableApps" -> usage.launchableApps(call.argument<Int>("withUsageDays") ?: 7)
            "saveRules" -> {
                store.saveRulesJson(call.argument<String>("json") ?: error("json missing"))
                BlockerEvents.emit("rulesChanged", emptyMap())
                // Any edit (new loud app, new quiet hours) must reach a running
                // engine, so start it here rather than relying on the caller.
                if (store.rules().loudApps.isNotEmpty() && Permissions.usageAccess(ctx)) {
                    main.post { UsageMonitorService.start(ctx) }
                }
                null
            }
            "rules" -> store.rulesJson()
            "startMonitor" -> {
                main.post { UsageMonitorService.start(ctx) }
                null
            }
            "stopMonitor" -> {
                main.post { UsageMonitorService.stop(ctx) }
                null
            }
            "todayStats" -> todayStats()
            "dailyTotals" ->
                usage.dailyLoudMinutes(call.argument<Int>("days") ?: 7, store.rules().loudApps)
                    .map { (d, m) -> mapOf("date" to d.toString(), "loudMinutes" to m) }
            "grantUnlock" -> {
                val pkg = call.argument<String>("package") ?: ShieldState.pkg ?: error("package missing")
                val reason = ShieldState.reason ?: BlockReason.LIMIT
                val left = store.grantUnlock(pkg, call.argument<Int>("minutes") ?: 5, reason)
                if (left != null) main.post { ShieldActivity.dismiss(ctx) }
                mapOf("ok" to (left != null), "unlocksLeft" to (left ?: store.unlocksLeft()))
            }
            "startFocus" -> {
                store.startFocus(
                    call.argument<Int>("minutes") ?: 25,
                    call.argument<Boolean>("strict") ?: false,
                    call.argument<String>("label") ?: "",
                )
                main.post { UsageMonitorService.start(ctx) }
                null
            }
            "endFocus" -> {
                val ok = store.endFocus(call.argument<Boolean>("force") ?: false)
                if (ok) {
                    main.post {
                        ShieldActivity.dismiss(ctx)
                        UsageMonitorService.refresh(ctx)
                    }
                }
                mapOf("ok" to ok)
            }
            "focusState" -> {
                val f = store.focus()
                mapOf(
                    "running" to (f != null),
                    "endsAtMs" to (f?.endsAtMs ?: 0L),
                    "strict" to (f?.strict ?: false),
                    "label" to (f?.label ?: ""),
                    "minutes" to (f?.minutes ?: 0),
                )
            }
            "goHome" -> {
                main.post { ShieldActivity.goHome(ctx) }
                null
            }
            "shieldContext" -> shieldContext()
            "dismissShield" -> {
                main.post { ShieldActivity.dismiss(ctx) }
                null
            }
            "deviceInfo" -> mapOf("manufacturer" to Build.MANUFACTURER.lowercase(), "sdk" to Build.VERSION.SDK_INT)
            "openAutostart" -> Autostart.open(ctx)
            "diagnostics" ->
                mapOf(
                    "serviceRunning" to UsageMonitorService.isRunning,
                    "lastSeenPackage" to ShieldState.lastSeenPkg,
                    "lastSeenMs" to ShieldState.lastSeenAt,
                    "lastBlockMs" to ShieldState.lastBlockAt,
                    "lastShownVia" to ShieldState.lastShownVia,
                    "lastError" to ShieldState.lastError,
                    "loudApps" to store.rules().loudApps.size,
                    "pro" to store.rules().pro,
                )
            else -> throw NotImplementedError()
        }

    private fun todayStats(): Map<String, Any> {
        val loud = store.rules().loudApps
        val intervals = usage.todayIntervals().filter { it.pkg in loud }
        val perApp = UsageMath.minutesByApp(intervals)
        return mapOf(
            "loudMinutes" to perApp.values.sum(),
            "pickups" to usage.pickupsToday(),
            "perApp" to perApp.map { (p, m) -> mapOf("package" to p, "minutes" to m) },
            "intervals" to
                UsageMath.merge(intervals).map {
                    mapOf("package" to it.pkg, "startMs" to it.startMs, "endMs" to it.endMs)
                },
            "blockedOpens" to store.blockedOpensToday(),
        )
    }

    private fun shieldContext(): Map<String, Any?> {
        val pkg = ShieldState.pkg
        // No reason once the block has ended: the pause screen then closes.
        val reason = ShieldState.reason?.takeIf { ShieldCheck.stillBlocked(ctx) }
        val rules = store.rules()
        val focus = store.focus()
        val used = pkg?.let { usage.todayMinutes(it) } ?: 0
        val canUnlock = reason != null && RuleEngine.canUnlock(reason, rules, focus, store.unlocksUsedToday())
        return mapOf(
            "package" to pkg,
            "label" to (ShieldState.label ?: pkg),
            "reason" to reason?.wire,
            "usedMin" to used,
            "limitMin" to (pkg?.let { rules.limitsMin[it] } ?: 0),
            "untilMs" to ShieldState.untilMs,
            "unlocksLeft" to store.unlocksLeft(),
            "maxUnlocks" to rules.maxUnlocksPerDay,
            "strict" to (!canUnlock && store.unlocksLeft() > 0),
        )
    }

    companion object {
        const val METHODS = "app.unloud/blocker"
        const val EVENTS = "app.unloud/blocker/events"
        private val io = Executors.newSingleThreadExecutor()

        fun register(
            ctx: Context,
            engine: FlutterEngine,
            withEvents: Boolean,
        ) {
            val messenger = engine.dartExecutor.binaryMessenger
            MethodChannel(messenger, METHODS).setMethodCallHandler(BlockerChannel(ctx.applicationContext))
            if (withEvents) {
                EventChannel(messenger, EVENTS).setStreamHandler(
                    object : EventChannel.StreamHandler {
                        override fun onListen(
                            arguments: Any?,
                            events: EventChannel.EventSink,
                        ) {
                            BlockerEvents.sink = events
                        }

                        override fun onCancel(arguments: Any?) {
                            BlockerEvents.sink = null
                        }
                    },
                )
            }
        }
    }
}
