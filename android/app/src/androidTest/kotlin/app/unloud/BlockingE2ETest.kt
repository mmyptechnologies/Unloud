package app.unloud

import android.content.Intent
import android.os.SystemClock
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import app.unloud.blocker.RuleStore
import app.unloud.blocker.ShieldOverlay
import app.unloud.blocker.ShieldState
import app.unloud.blocker.UsageMonitorService
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * End to end on an emulator: with an all-day quiet window on another app,
 * starting the monitor and opening that app must bring up the pause screen.
 */
@RunWith(AndroidJUnit4::class)
class BlockingE2ETest {
    private val inst = InstrumentationRegistry.getInstrumentation()
    private val ctx = inst.targetContext

    private fun shell(cmd: String) = inst.uiAutomation.executeShellCommand(cmd).close()

    private fun waitFor(
        ms: Long,
        check: () -> Boolean,
    ): Boolean {
        val end = SystemClock.uptimeMillis() + ms
        while (SystemClock.uptimeMillis() < end) {
            if (check()) return true
            SystemClock.sleep(200)
        }
        return check()
    }

    @Test
    fun quietHoursPauseTheLoudApp() {
        shell("appops set ${ctx.packageName} GET_USAGE_STATS allow")
        shell("appops set ${ctx.packageName} SYSTEM_ALERT_WINDOW allow")
        shell("pm grant ${ctx.packageName} android.permission.POST_NOTIFICATIONS")

        // Any launchable app that isn't Unloud or Settings.
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val target =
            ctx.packageManager.queryIntentActivities(launcher, 0)
                .map { it.activityInfo.packageName }
                .first { it != ctx.packageName && !it.contains("settings") }

        RuleStore(ctx).saveRulesJson(
            """
            {"loudApps":["$target"],"limits":{},
             "quietHours":[{"id":"t","name":"Test","start":"00:00","end":"23:59",
               "days":[1,2,3,4,5,6,7],"enabled":true,"apps":"all"}],
             "strict":false,"maxUnlocksPerDay":3,"pro":true}
            """.trimIndent(),
        )
        inst.runOnMainSync { UsageMonitorService.start(ctx) }
        assertTrue("monitor service did not start: ${ShieldState.lastError}", waitFor(5_000) { UsageMonitorService.isRunning })

        ctx.startActivity(ctx.packageManager.getLaunchIntentForPackage(target)!!.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        val shown = waitFor(10_000) { ShieldState.isShowing && ShieldState.pkg == target }
        assertTrue(
            "pause screen not shown for $target; last seen ${ShieldState.lastSeenPkg}, via ${ShieldState.lastShownVia}, error ${ShieldState.lastError}",
            shown,
        )
        assertNotNull(ShieldState.lastShownVia)
        println("UNLOUD_E2E shown via ${ShieldState.lastShownVia} for $target")
    }

    @Test
    fun endingGoQuietClosesThePauseScreen() {
        shell("appops set ${ctx.packageName} GET_USAGE_STATS allow")
        shell("appops set ${ctx.packageName} SYSTEM_ALERT_WINDOW allow")
        shell("pm grant ${ctx.packageName} android.permission.POST_NOTIFICATIONS")
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val target =
            ctx.packageManager.queryIntentActivities(launcher, 0)
                .map { it.activityInfo.packageName }
                .first { it != ctx.packageName && !it.contains("settings") }

        // Loud app, no quiet hours: only Go quiet blocks it.
        val store = RuleStore(ctx)
        store.saveRulesJson(
            """{"loudApps":["$target"],"limits":{},"quietHours":[],"strict":false,"maxUnlocksPerDay":3,"pro":true}""",
        )
        store.startFocus(25, false, "Test")
        inst.runOnMainSync { UsageMonitorService.start(ctx) }
        assertTrue(waitFor(5_000) { UsageMonitorService.isRunning })

        ctx.startActivity(ctx.packageManager.getLaunchIntentForPackage(target)!!.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        assertTrue("pause screen not shown", waitFor(10_000) { ShieldState.isShowing && ShieldState.pkg == target })

        // Go quiet ends (as when the timer runs out); the screen must go away.
        store.clearFocus()
        val closed = waitFor(10_000) { !ShieldState.isShowing && ShieldState.activity == null && !ShieldOverlay.isShowing }
        assertTrue("pause screen still up after Go quiet ended (via ${ShieldState.lastShownVia})", closed)

        // And opening the app again must not bring it back.
        ctx.startActivity(ctx.packageManager.getLaunchIntentForPackage(target)!!.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        SystemClock.sleep(4_000)
        assertTrue("pause screen came back after Go quiet ended", !ShieldState.isShowing && !ShieldOverlay.isShowing)
    }
}
