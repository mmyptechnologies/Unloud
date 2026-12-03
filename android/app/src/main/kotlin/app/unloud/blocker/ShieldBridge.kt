package app.unloud.blocker

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Tells the shield engine's Dart side to reload what it is blocking. */
object ShieldBridge {
    const val CHANNEL = "app.unloud/shield"

    fun refresh(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).invokeMethod("refresh", null)
    }
}
