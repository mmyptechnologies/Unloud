package app.unloud.blocker

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Restarts monitoring after a reboot (specialUse may start from BOOT_COMPLETED on Android 15+). */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(
        context: Context,
        intent: Intent,
    ) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        if (RuleStore(context).rules().loudApps.isEmpty()) return
        runCatching { UsageMonitorService.start(context) }
    }
}
