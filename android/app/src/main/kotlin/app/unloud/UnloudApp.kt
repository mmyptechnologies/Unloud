package app.unloud

import android.app.Application
import app.unloud.channel.BlockerChannel
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

/** Pre-warms the "shield" Flutter engine so the pause screen appears in ~100 ms. */
class UnloudApp : Application() {
    override fun onCreate() {
        super.onCreate()
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(this)
        loader.ensureInitializationComplete(this, null)
        val engine = FlutterEngine(this)
        BlockerChannel.register(this, engine, withEvents = false)
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                loader.findAppBundlePath(),
                "package:unloud/shield_main.dart",
                "shieldMain",
            ),
        )
        FlutterEngineCache.getInstance().put(SHIELD_ENGINE, engine)
    }

    companion object {
        const val SHIELD_ENGINE = "shield"
    }
}
