// OEM "autostart" / background-launch screens (docs/04 "Survival"). These
// are private activities that move between OS versions, so each is tried in
// turn and the caller falls back to written steps when none opens.
package app.unloud.blocker

import android.content.ComponentName
import android.content.Context
import android.content.Intent

object Autostart {
    private val candidates =
        listOf(
            // Xiaomi / Redmi / POCO (MIUI, HyperOS)
            "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
            // Oppo / Realme (ColorOS, realme UI)
            "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
            "com.coloros.safecenter" to "com.coloros.safecenter.startupapp.StartupAppListActivity",
            "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
            // Vivo / iQOO
            "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
            "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
            // OnePlus (older OxygenOS)
            "com.oneplus.security" to "com.oneplus.security.chainlaunch.view.ChainLaunchAppListActivity",
            // Samsung: battery settings (background usage limits)
            "com.samsung.android.lool" to "com.samsung.android.sm.ui.battery.BatteryActivity",
        )

    /** Opens the first OEM screen that exists. False when none does. */
    fun open(ctx: Context): Boolean {
        for ((pkg, cls) in candidates) {
            val intent = Intent().setComponent(ComponentName(pkg, cls)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                ctx.startActivity(intent)
                return true
            } catch (_: Exception) {
                // Not on this phone, or not exported: try the next one.
            }
        }
        return false
    }
}
