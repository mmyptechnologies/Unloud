package app.unloud.blocker

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/** Pushes events (focusEnded, rulesChanged) to the main app's Dart side when it is listening. */
object BlockerEvents {
    @Volatile var sink: EventChannel.EventSink? = null
    private val main = Handler(Looper.getMainLooper())

    fun emit(
        type: String,
        data: Map<String, Any?>,
    ) {
        main.post { sink?.success(mapOf("type" to type) + data) }
    }
}
