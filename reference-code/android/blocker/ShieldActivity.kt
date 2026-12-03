// Reference skeleton: pre-warmed Flutter engine for the pause screen + the activity that hosts it.
// Put UnloudApp in android/app/src/main/kotlin/app/unloud/UnloudApp.kt and set android:name=".UnloudApp" on <application>.
// Dart side: lib/shield_main.dart →  @pragma('vm:entry-point') void shieldMain() => runApp(const ShieldApp());
package app.unloud.blocker

import android.app.Application
import android.content.Context
import android.content.Intent
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

class UnloudApp : Application() {
    override fun onCreate() {
        super.onCreate()
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(this)
        loader.ensureInitializationComplete(this, null)
        val engine = FlutterEngine(this)
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "shieldMain"),
        )
        // Register the blocker MethodChannel on this engine too (shieldContext, grantUnlock, goHome).
        // BlockerChannel.register(this, engine)
        FlutterEngineCache.getInstance().put(SHIELD_ENGINE, engine)
    }

    companion object { const val SHIELD_ENGINE = "shield" }
}

class ShieldActivity : FlutterActivity() {

    override fun provideFlutterEngine(context: Context): FlutterEngine? =
        FlutterEngineCache.getInstance().get(UnloudApp.SHIELD_ENGINE)

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun onResume() {
        super.onResume()
        ShieldState.isShowing = true
        // Tell Dart to refresh its context (EventChannel "rulesChanged" or a dedicated "shieldShown" event).
    }

    override fun onPause() {
        ShieldState.isShowing = false
        super.onPause()
    }

    @Deprecated("Back = Close: send the user home, never back into the blocked app.")
    override fun onBackPressed() {
        goHome(this)
    }

    companion object {
        fun goHome(ctx: Context) {
            ctx.startActivity(
                Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            if (ctx is ShieldActivity) ctx.finish()
        }
    }
}
// Modern alternative to onBackPressed: register an OnBackPressedCallback in onCreate (androidx.activity).
