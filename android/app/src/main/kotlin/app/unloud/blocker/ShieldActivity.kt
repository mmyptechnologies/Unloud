package app.unloud.blocker

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Build
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import app.unloud.UnloudApp
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache

/** Hosts the pause screen on the pre-warmed "shield" Flutter engine. */
class ShieldActivity : FlutterActivity() {
    override fun provideFlutterEngine(context: Context): FlutterEngine? =
        FlutterEngineCache.getInstance().get(UnloudApp.SHIELD_ENGINE)

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        // The overlay fallback may hold the engine; the activity takes over.
        ShieldOverlay.hide(this)
        super.onCreate(savedInstanceState)
        // Back = Close: send the user home, never back into the blocked app.
        // Above Flutter's own callback so the root route can't pop the shield.
        if (Build.VERSION.SDK_INT >= 33) {
            onBackInvokedDispatcher.registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_OVERLAY,
                backCallback!!,
            )
        }
    }

    private val backCallback: OnBackInvokedCallback? =
        if (Build.VERSION.SDK_INT >= 33) OnBackInvokedCallback { goHome(this) } else null

    @Deprecated("Pre-Android 13 back handling")
    @Suppress("DEPRECATION")
    override fun onBackPressed() = goHome(this)

    override fun onResume() {
        super.onResume()
        // Brought back after the block ended (or after the phone restarted
        // Unloud and the state was lost): nothing to pause, so close.
        if (!ShieldCheck.stillBlocked(this)) {
            finish()
            return
        }
        ShieldOverlay.hide(this)
        ShieldState.isShowing = true
        ShieldState.activity = this
        ShieldState.lastShownVia = "activity"
        flutterEngine?.let { ShieldBridge.refresh(it) }
    }

    override fun onPause() {
        ShieldState.isShowing = false
        super.onPause()
    }

    override fun onDestroy() {
        if (ShieldState.activity === this) ShieldState.activity = null
        super.onDestroy()
    }

    companion object {
        fun goHome(ctx: Context) {
            ctx.startActivity(
                Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            ShieldState.activity?.finish()
            ShieldOverlay.hide(ctx)
        }

        /** Closes the pause screen (activity or overlay) after an unlock. */
        fun dismiss(ctx: Context) {
            ShieldState.activity?.finish()
            ShieldState.activity = null
            ShieldState.isShowing = false
            ShieldOverlay.hide(ctx)
        }
    }
}

/** What the shield engine shows; read by BlockerChannel.shieldContext. */
object ShieldState {
    @Volatile var isShowing = false

    @Volatile var activity: ShieldActivity? = null

    @Volatile var pkg: String? = null

    @Volatile var label: String? = null

    @Volatile var reason: BlockReason? = null

    @Volatile var untilMs: Long = 0

    // Diagnostics for the "Blocking check" screen.
    @Volatile var lastSeenPkg: String? = null

    @Volatile var lastSeenAt: Long = 0

    @Volatile var lastBlockAt: Long = 0

    @Volatile var lastShownVia: String? = null

    @Volatile var lastError: String? = null

    fun set(
        p: String,
        l: String,
        r: BlockReason,
        until: Long,
    ) {
        pkg = p
        label = l
        reason = r
        untilMs = until
    }
}
