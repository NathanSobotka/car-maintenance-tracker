package com.nathansobotka.car_vitals

import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.View
import com.google.android.gms.maps.CameraUpdateFactory
import com.google.android.gms.maps.GoogleMap
import com.google.android.gms.maps.GoogleMapOptions
import com.google.android.gms.maps.MapView
import com.google.android.gms.maps.MapsInitializer
import com.google.android.gms.maps.model.CameraPosition
import com.google.android.gms.maps.model.LatLng
import com.google.android.gms.maps.model.MapStyleOptions
import java.io.File
import java.io.FileOutputStream
import java.util.Locale
import kotlin.math.cos
import kotlin.math.pow

/**
 * A picture of the real Google map around a parking spot, for the Parked map
 * home screen widget. Uses the Maps SDK's lite mode (the same key as the
 * parking screen; native maps have no per view charge). The map is laid out
 * off screen, photographed, and saved as a PNG. Flutter draws the pin and the
 * text over it. One file per spot, size and theme, so a redraw with nothing
 * new reuses the file.
 */
object MapSnapshot {
    private const val TAG = "CarVitalsMap"
    private const val TIMEOUT_MS = 12_000L
    private const val KEEP = 6
    private const val LOGO_BAND_DP = 34f
    private val main = Handler(Looper.getMainLooper())

    fun hasKey(context: Context): Boolean {
        val info = context.packageManager.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
        return !info.metaData?.getString("com.google.android.geo.API_KEY").isNullOrBlank()
    }

    /**
     * Calls [done] on the main thread with the PNG path, or null when there is
     * no key or the map did not load in time. [style] is a Maps style JSON, or
     * null for Google's normal look.
     */
    fun make(
        context: Context,
        lat: Double,
        lng: Double,
        width: Int,
        height: Int,
        zoom: Float,
        style: String?,
        done: (String?) -> Unit,
    ) {
        if (!hasKey(context) || width <= 0 || height <= 0) return done(null)
        val dir = File(context.filesDir, "widget_maps").apply { mkdirs() }
        val name = String.format(
            Locale.US, "v2_%.5f_%.5f_%dx%d_%.1f_%08x.png",
            lat, lng, width, height, zoom, (style ?: "").hashCode(),
        )
        val file = File(dir, name)
        if (file.length() > 0) return done(file.path)

        MapsInitializer.initialize(context.applicationContext)
        // The Google logo must stay visible, and the widget's text covers the
        // bottom corners. Padding everything but a top band moves the logo to
        // the top left; it also moves the camera's centre up into that band,
        // so the target is moved north by the same distance to keep the spot
        // in the middle of the picture.
        val density = context.resources.displayMetrics.density
        val bottomPad = (height - LOGO_BAND_DP * density).toInt().coerceAtLeast(0)
        val shiftDp = bottomPad / 2.0 / density
        val dLat = shiftDp * 360.0 * cos(Math.toRadians(lat)) / (256.0 * 2.0.pow(zoom.toDouble()))
        val target = LatLng(lat + dLat, lng)
        val options = GoogleMapOptions()
            .liteMode(true)
            .camera(CameraPosition.fromLatLngZoom(target, zoom))
            .mapToolbarEnabled(false)
            .compassEnabled(false)
        val view = MapView(context, options)
        var finished = false
        lateinit var timeout: Runnable
        fun finish(path: String?) {
            if (finished) return
            finished = true
            main.removeCallbacks(timeout)
            runCatching {
                view.onPause()
                view.onStop()
                view.onDestroy()
            }
            done(path)
        }
        timeout = Runnable {
            Log.w(TAG, "Map did not load in time")
            finish(null)
        }
        main.postDelayed(timeout, TIMEOUT_MS)

        try {
            view.onCreate(null)
            view.onStart()
            view.onResume()
            view.measure(
                View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY),
                View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY),
            )
            view.layout(0, 0, width, height)
            view.getMapAsync { map ->
                map.mapType = GoogleMap.MAP_TYPE_NORMAL
                map.uiSettings.isMapToolbarEnabled = false
                if (style != null) runCatching { map.setMapStyle(MapStyleOptions(style)) }
                map.setPadding(0, 0, 0, bottomPad)
                map.moveCamera(CameraUpdateFactory.newLatLngZoom(target, zoom))
                map.setOnMapLoadedCallback {
                    // Lite mode draws a picture into the view once loaded; lay it
                    // out again so it fills the size, then photograph it.
                    view.measure(
                        View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY),
                        View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY),
                    )
                    view.layout(0, 0, width, height)
                    map.snapshot { shot ->
                        val bitmap = shot ?: drawView(view, width, height)
                        finish(bitmap?.let { save(it, file, dir) })
                    }
                }
            }
        } catch (e: Throwable) {
            Log.e(TAG, "Map picture failed", e)
            finish(null)
        }
    }

    private fun drawView(view: View, width: Int, height: Int): Bitmap? = runCatching {
        Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).also { view.draw(Canvas(it)) }
    }.getOrNull()

    private fun save(bitmap: Bitmap, file: File, dir: File): String? = try {
        val tmp = File(dir, "${file.name}.tmp")
        FileOutputStream(tmp).use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        tmp.renameTo(file)
        // Keep the newest few: one per car, and the other theme.
        dir.listFiles { f -> f.name.endsWith(".png") }
            ?.sortedByDescending { it.lastModified() }
            ?.drop(KEEP)
            ?.forEach { it.delete() }
        file.path
    } catch (e: Exception) {
        Log.e(TAG, "Map picture not saved", e)
        null
    }
}
