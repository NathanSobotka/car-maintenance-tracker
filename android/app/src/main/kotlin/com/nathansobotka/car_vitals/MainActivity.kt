package com.nathansobotka.car_vitals

import android.annotation.SuppressLint
import android.bluetooth.BluetoothManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts Flutter, plus the "car_vitals/tracking" channel the Dart side uses to
 * link cars, read finished trips and run a test trip.
 */
// A FragmentActivity, which Android's unlock prompt (the Glovebox) needs.
class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null
    private var widgetChannel: MethodChannel? = null

    /** A widget tap or setup request that arrived before Dart asked. */
    private var pendingWidget: Map<String, Any>? = null

    private val widgetsReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            widgetChannel?.invokeMethod("changed", null)
        }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        pendingWidget = widgetIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val w = widgetIntent(intent) ?: return
        val ch = widgetChannel
        if (ch == null) pendingWidget = w else ch.invokeMethod("open", w)
    }

    /** {"tap": payload} or {"configure": widgetId} from a widget, else null. */
    private fun widgetIntent(intent: Intent?): Map<String, Any>? {
        val extras = intent?.extras ?: return null
        if (extras.containsKey(HomeWidgets.EXTRA_CONFIGURE)) {
            return mapOf("configure" to extras.getInt(HomeWidgets.EXTRA_CONFIGURE))
        }
        val tap = extras.getString(HomeWidgets.EXTRA_TAP) ?: return null
        return mapOf("tap" to tap)
    }

    private val eventsReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            channel?.invokeMethod("eventsReady", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        BackgroundRefresh.appAlive = true
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "car_vitals/tracking")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "pairedDevices" -> result.success(pairedDevices())
                    "setLinks" -> {
                        val list = call.argument<List<Map<String, Any>>>("links") ?: emptyList()
                        TrackingStore.setLinks(this, list.map {
                            Link(it["address"] as String, (it["vehicleId"] as Number).toInt(), it["name"] as String)
                        })
                        result.success(null)
                    }
                    // Hides the Glovebox from screenshots and the recent apps list.
                    "setSecure" -> {
                        if (call.argument<Boolean>("on") == true) {
                            window.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                    "photoAnalyze" -> {
                        val path = call.argument<String>("path")!!
                        Thread {
                            val share = try { CarPhoto.transparentShare(path) } catch (e: Throwable) { 0.0 }
                            runOnUiThread { result.success(mapOf("alreadyCutout" to (share >= CarPhoto.CUTOUT_MIN_TRANSPARENT))) }
                        }.start()
                    }
                    "photoCutout" -> {
                        val input = call.argument<String>("input")!!
                        val output = call.argument<String>("output")!!
                        Thread {
                            try {
                                CarPhoto.cutout(this, input, output) { error -> runOnUiThread { result.success(error) } }
                            } catch (e: Throwable) {
                                runOnUiThread { result.success("The cutout failed: ${e.message}") }
                            }
                        }.start()
                    }
                    "photoShrink" -> {
                        val input = call.argument<String>("input")!!
                        val output = call.argument<String>("output")!!
                        val maxSide = call.argument<Int>("maxSide") ?: 600
                        Thread {
                            val error = try { CarPhoto.trimAndShrink(input, output, maxSide) } catch (e: Throwable) { "Could not shrink the photo: ${e.message}" }
                            runOnUiThread { result.success(error) }
                        }.start()
                    }
                    "events" -> result.success(TrackingStore.events(this))
                    "ack" -> {
                        val ids = call.argument<List<String>>("ids") ?: emptyList()
                        TrackingStore.ack(this, ids.toSet())
                        result.success(null)
                    }
                    "activeTrip" -> result.success(activeTrip())
                    "startTestTrip" -> {
                        val vehicleId = call.argument<Int>("vehicleId")!!
                        val name = call.argument<String>("name") ?: "car"
                        startForegroundService(TripService.startIntent(this, Link("test-$vehicleId", vehicleId, name), isTest = true))
                        result.success(null)
                    }
                    "endTrip" -> {
                        if (TripService.running) startService(TripService.endIntent(this)) else TripService.finishSaved(this)
                        result.success(null)
                    }
                    "hasMapsKey" -> result.success(hasMapsKey())
                    "lastLocation" -> result.success(lastLocation())
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("tracking", e.message, null)
            }
        }
        val wc = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "car_vitals/widgets")
        widgetChannel = wc
        wc.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "list" -> result.success(HomeWidgets.list(this))
                    "mapImage" -> MapSnapshot.make(
                        this,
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
                        HomeWidgets.apply(this, items)
                        result.success(null)
                    }
                    "pin" -> result.success(
                        HomeWidgets.pin(this, call.argument<String>("size")!!, call.argument<String>("token")!!),
                    )
                    "initial" -> {
                        result.success(pendingWidget)
                        pendingWidget = null
                    }
                    "toBackground" -> {
                        moveTaskToBack(true)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("widgets", e.message, null)
            }
        }
        val widgetFilter = IntentFilter(HomeWidgets.ACTION_CHANGED)
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(widgetsReceiver, widgetFilter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(widgetsReceiver, widgetFilter)
        }
        val filter = IntentFilter(TrackingStore.ACTION_EVENTS)
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(eventsReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(eventsReceiver, filter)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        try {
            unregisterReceiver(eventsReceiver)
        } catch (_: Exception) {
        }
        try {
            unregisterReceiver(widgetsReceiver)
        } catch (_: Exception) {
        }
        widgetChannel?.setMethodCallHandler(null)
        widgetChannel = null
        channel?.setMethodCallHandler(null)
        channel = null
        BackgroundRefresh.appAlive = false
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** Paired (bonded) devices, or null without the Nearby devices permission. */
    @SuppressLint("MissingPermission")
    private fun pairedDevices(): List<Map<String, String>>? {
        if (Build.VERSION.SDK_INT >= 31 &&
            checkSelfPermission(android.Manifest.permission.BLUETOOTH_CONNECT) != PackageManager.PERMISSION_GRANTED
        ) return null
        val adapter = getSystemService(BluetoothManager::class.java)?.adapter ?: return emptyList()
        return adapter.bondedDevices.orEmpty()
            .map { mapOf("name" to (it.name ?: it.address), "address" to it.address) }
            .sortedBy { it["name"]!!.lowercase() }
    }

    private fun activeTrip(): Map<String, Any>? {
        val t = TrackingStore.active(this) ?: return null
        return mapOf(
            "vehicleId" to t.vehicleId,
            "startedAt" to t.startedAt,
            "meters" to t.meters,
            "isTest" to t.isTest,
            "running" to TripService.running,
        )
    }

    /** The newest last known position from any provider, any age. */
    @SuppressLint("MissingPermission")
    private fun lastLocation(): Map<String, Double>? {
        if (!TripService.hasLocation(this)) return null
        val lm = getSystemService(android.location.LocationManager::class.java) ?: return null
        val best = lm.getProviders(true)
            .mapNotNull { runCatching { lm.getLastKnownLocation(it) }.getOrNull() }
            .maxByOrNull { it.elapsedRealtimeNanos } ?: return null
        return mapOf("lat" to best.latitude, "lon" to best.longitude)
    }

    private fun hasMapsKey(): Boolean {
        val info = packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
        val key = info.metaData?.getString("com.google.android.geo.API_KEY")
        return !key.isNullOrBlank()
    }
}
