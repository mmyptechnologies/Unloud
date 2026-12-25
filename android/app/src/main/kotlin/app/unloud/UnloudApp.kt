package app.unloud

import android.app.Application
import app.unloud.channel.BlockerChannel
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

/** The second engine is needed only when the blocker runs. */
class UnloudApp : Application() {
    @androidx.annotation.MainThread
    fun shieldEngine(): FlutterEngine {
        FlutterEngineCache.getInstance().get(SHIELD_ENGINE)?.let { return it }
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
        return engine
    }

    companion object {
        const val SHIELD_ENGINE = "shield"
    }
}
