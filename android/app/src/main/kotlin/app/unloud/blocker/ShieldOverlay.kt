// Fallback pause screen drawn as a "display over other apps" window.
//
// Some phones (Xiaomi/HyperOS, Oppo/Realme, Vivo) add their own switch that
// stops apps opening screens from the background, so ShieldActivity never
// appears even with the overlay permission. Overlay windows are still
// allowed there, so when the activity hasn't shown up in time the same
// Flutter pause screen (the cached "shield" engine) is put in an overlay.
package app.unloud.blocker

import android.content.Context
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import app.unloud.UnloudApp
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngineCache

object ShieldOverlay {
    private val main = Handler(Looper.getMainLooper())
    private var root: View? = null
    private var flutterView: FlutterView? = null

    val isShowing: Boolean get() = root != null

    /** Shows the overlay. Main thread only. False if it couldn't. */
    fun show(ctx: Context): Boolean {
        if (root != null) return true
        if (!Permissions.overlay(ctx)) return false
        val engine = FlutterEngineCache.getInstance().get(UnloudApp.SHIELD_ENGINE) ?: return false
        val app = ctx.applicationContext
        val wm = app.getSystemService(WindowManager::class.java)
        return try {
            val view = FlutterView(app)
            val frame =
                object : FrameLayout(app) {
                    // Back = Close, like the activity: go home, never back into the app.
                    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
                        if (event.keyCode == KeyEvent.KEYCODE_BACK) {
                            if (event.action == KeyEvent.ACTION_UP) ShieldActivity.goHome(app)
                            return true
                        }
                        return super.dispatchKeyEvent(event)
                    }
                }
            frame.addView(view, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
            val params =
                WindowManager.LayoutParams(
                    WindowManager.LayoutParams.MATCH_PARENT,
                    WindowManager.LayoutParams.MATCH_PARENT,
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                        WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
                    PixelFormat.OPAQUE,
                )
            if (Build.VERSION.SDK_INT >= 28) {
                params.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
            wm.addView(frame, params)
            view.attachToFlutterEngine(engine)
            engine.lifecycleChannel.appIsResumed()
            ShieldBridge.refresh(engine)
            root = frame
            flutterView = view
            true
        } catch (e: Exception) {
            ShieldState.lastError = e.javaClass.simpleName + ": " + e.message
            hideNow(ctx)
            false
        }
    }

    /** Removes the overlay if it is showing. Safe from any thread. */
    fun hide(ctx: Context) {
        if (Looper.myLooper() == Looper.getMainLooper()) hideNow(ctx) else main.post { hideNow(ctx) }
    }

    private fun hideNow(ctx: Context) {
        val r = root
        root = null
        flutterView?.let { v ->
            runCatching {
                FlutterEngineCache.getInstance().get(UnloudApp.SHIELD_ENGINE)?.lifecycleChannel?.appIsPaused()
                v.detachFromFlutterEngine()
            }
        }
        flutterView = null
        if (r != null) {
            runCatching { ctx.applicationContext.getSystemService(WindowManager::class.java).removeView(r) }
        }
        if (ShieldState.activity == null) ShieldState.isShowing = false
    }
}
