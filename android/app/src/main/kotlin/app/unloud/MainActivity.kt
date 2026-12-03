package app.unloud

import app.unloud.blocker.RuleStore
import app.unloud.blocker.UsageMonitorService
import app.unloud.channel.BlockerChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        BlockerChannel.register(this, flutterEngine, withEvents = true)
    }

    override fun onResume() {
        super.onResume()
        ensureRunning()
    }

    override fun onPause() {
        // Last chance to start while in the foreground (Android 12+ refuses
        // foreground-service starts from the background).
        ensureRunning()
        super.onPause()
    }

    // Survival: restart monitoring whenever the app is opened and rules exist.
    private fun ensureRunning() {
        if (!UsageMonitorService.isRunning && RuleStore(this).rules().loudApps.isNotEmpty()) {
            runCatching { UsageMonitorService.start(this) }
        }
    }
}
