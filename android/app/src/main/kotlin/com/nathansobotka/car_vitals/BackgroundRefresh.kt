package com.nathansobotka.car_vitals

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * After a drive ends with the app closed, starts the app's Dart code without
 * a screen (backgroundMain in main.dart) to save the trip, redraw the home
 * screen widgets and reschedule reminders. When the app is open, it does
 * this itself on TrackingStore.ACTION_EVENTS, so nothing runs here.
 */
object BackgroundRefresh {
    private const val TAG = "CarVitals"
    private const val TIMEOUT_MS = 90_000L

    /** True while MainActivity has a Flutter engine. */
    @Volatile
    var appAlive = false

    private val main = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private var app: Context? = null
    private var again = false
    private val timeout = Runnable {
        Log.w(TAG, "Background refresh timed out")
        stop()
    }

    fun run(context: Context) {
        val appContext = context.applicationContext
        main.post {
            if (appAlive) return@post
            if (engine != null) {
                // Another drive ended while one refresh runs: go again after.
                again = true
                return@post
            }
            try {
                start(appContext)
            } catch (e: Throwable) {
                Log.e(TAG, "Background refresh could not start", e)
                stop()
            }
        }
    }

    private fun start(context: Context) {
        app = context
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(context)
        loader.ensureInitializationComplete(context, null)
        val e = FlutterEngine(context)
        engine = e
        val messenger = e.dartExecutor.binaryMessenger
        MethodChannel(messenger, "car_vitals/tracking").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "events" -> result.success(TrackingStore.events(context))
                    "ack" -> {
                        TrackingStore.ack(context, (call.argument<List<String>>("ids") ?: emptyList()).toSet())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (ex: Exception) {
                result.error("tracking", ex.message, null)
            }
        }
        MethodChannel(messenger, "car_vitals/widgets").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "list" -> result.success(HomeWidgets.list(context))
                    "mapImage" -> MapSnapshot.make(
                        context,
                        call.argument<Double>("lat")!!,
                        call.argument<Double>("lng")!!,
                        call.argument<Int>("width")!!,
                        call.argument<Int>("height")!!,
                        (call.argument<Double>("zoom") ?: 16.0).toFloat(),
                        call.argument<String>("style"),
                    ) { path -> result.success(path) }
                    "apply" -> {
                        @Suppress("UNCHECKED_CAST")
                        val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                        HomeWidgets.apply(context, items)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (ex: Exception) {
                result.error("widgets", ex.message, null)
            }
        }
        MethodChannel(messenger, "car_vitals/background").setMethodCallHandler { call, result ->
            result.success(null)
            if (call.method == "done") main.post { finished() }
        }
        main.postDelayed(timeout, TIMEOUT_MS)
        Log.i(TAG, "Background refresh started")
        e.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "backgroundMain"),
        )
    }

    private fun finished() {
        Log.i(TAG, "Background refresh done")
        val rerun = again
        val context = app
        stop()
        if (rerun && context != null) run(context)
    }

    private fun stop() {
        main.removeCallbacks(timeout)
        again = false
        try {
            engine?.destroy()
        } catch (e: Throwable) {
            Log.w(TAG, "Background engine did not close cleanly", e)
        }
        engine = null
    }
}
