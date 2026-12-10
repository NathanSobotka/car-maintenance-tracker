package com.nathansobotka.car_vitals

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import java.util.Locale

/**
 * Measures one drive with GPS while the phone is connected to the car
 * (DESIGN.md, Phase 7 build design). A foreground service of type location,
 * with a quiet ongoing notification.
 */
class TripService : Service(), LocationListener {
    private val handler = Handler(Looper.getMainLooper())
    private var trip: ActiveTrip? = null
    private var meter = DistanceMeter()
    private var lastShownMeters = -1.0
    private var listening = false

    private val tick = object : Runnable {
        override fun run() {
            val t = trip ?: return
            save()
            if (System.currentTimeMillis() - t.startedAt > MAX_TRIP_MS) {
                Log.i(TAG, "Trip ran over 8 hours, ending it")
                finish()
                return
            }
            handler.postDelayed(this, SAVE_EVERY_MS)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_END -> {
                // Started only to end: still has to call startForeground on
                // newer Android, or the system stops the app.
                showForeground(trip)
                finish()
            }
            ACTION_START -> {
                val address = intent.getStringExtra(EXTRA_ADDRESS) ?: return stopNow()
                val vehicleId = intent.getIntExtra(EXTRA_VEHICLE_ID, -1)
                val name = intent.getStringExtra(EXTRA_NAME) ?: "car"
                val isTest = intent.getBooleanExtra(EXTRA_TEST, false)
                val current = trip
                if (current != null && current.address.equals(address, ignoreCase = true)) {
                    showForeground(current) // already tracking this car
                } else {
                    if (current != null) finishTrip() // another car: close that trip first
                    begin(ActiveTrip(address, vehicleId, name, System.currentTimeMillis(), 0.0, isTest, System.currentTimeMillis()))
                }
            }
            else -> {
                // Restarted by the system after it killed the service.
                val saved = TrackingStore.active(this) ?: return stopNow()
                meter = DistanceMeter(saved.meters)
                begin(saved, resumed = true)
            }
        }
        return START_STICKY
    }

    private fun stopNow(): Int {
        showForeground(null)
        stopForegroundCompat()
        stopSelf()
        return START_NOT_STICKY
    }

    private fun begin(t: ActiveTrip, resumed: Boolean = false) {
        trip = t
        if (!resumed) meter = DistanceMeter()
        running = true
        showForeground(t)
        save()
        startLocation()
        handler.removeCallbacks(tick)
        handler.postDelayed(tick, SAVE_EVERY_MS)
        TrackingStore.announce(this) // an open app shows "Driving now"
        if (!resumed) notifyStarted(this, t)
        Log.i(TAG, "Tracking ${t.name}${if (resumed) " (resumed)" else ""}")
    }

    @SuppressLint("MissingPermission")
    private fun startLocation() {
        if (listening) return
        if (!hasLocation(this)) {
            Log.w(TAG, "No location permission, cannot measure")
            notifyProblem(this, "CarVitals cannot measure drives", "Location permission is off. Open CarVitals to turn it on.")
            finish()
            return
        }
        val lm = getSystemService(LOCATION_SERVICE) as LocationManager
        try {
            lm.requestLocationUpdates(LocationManager.GPS_PROVIDER, 1000L, 0f, this, Looper.getMainLooper())
            listening = true
        } catch (e: Exception) {
            Log.w(TAG, "GPS updates refused: $e")
        }
    }

    private fun stopLocation() {
        if (!listening) return
        (getSystemService(LOCATION_SERVICE) as LocationManager).removeUpdates(this)
        listening = false
    }

    override fun onLocationChanged(location: Location) {
        val t = trip ?: return
        val fix = Fix(location.latitude, location.longitude, if (location.hasAccuracy()) location.accuracy else null, location.time)
        meter.add(fix)
        // Update the notification about every 0.1 mile.
        if (meter.meters - lastShownMeters >= 160) {
            lastShownMeters = meter.meters
            showForeground(t)
        }
    }

    override fun onProviderDisabled(provider: String) {}

    override fun onProviderEnabled(provider: String) {}

    private fun save() {
        val t = trip ?: return
        val updated = t.copy(meters = meter.meters, savedAt = System.currentTimeMillis())
        trip = updated
        TrackingStore.saveActive(this, updated)
    }

    /** Closes the current trip and queues it and the parking spot. */
    private fun finishTrip() {
        val t = trip ?: return
        val now = System.currentTimeMillis()
        val parking = meter.parkingFix(now) ?: lastKnownFix(this, now)
        record(this, t, now, meter.meters, parking)
        trip = null
        TrackingStore.saveActive(this, null)
    }

    private fun finish() {
        finishTrip()
        stopLocation()
        handler.removeCallbacks(tick)
        running = false
        stopForegroundCompat()
        stopSelf()
    }

    override fun onDestroy() {
        // Killed or stopped: progress is already saved, so nothing is lost.
        stopLocation()
        handler.removeCallbacks(tick)
        running = false
        super.onDestroy()
    }

    private fun showForeground(t: ActiveTrip?) {
        ensureChannel(this)
        val miles = meter.meters / METERS_PER_MILE
        val text = if (t == null) "Finishing the drive" else
            String.format(Locale.US, "%s, %.1f mi so far", if (t.isTest) "Test trip" else "Tracking a drive in your ${t.name}", miles)
        val notification = Notification.Builder(this, CHANNEL_TRACKING)
            .setSmallIcon(R.drawable.ic_launcher_monochrome)
            .setContentTitle(if (t?.isTest == true) "CarVitals test trip" else "CarVitals")
            .setContentText(text)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openApp(this))
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun stopForegroundCompat() {
        stopForeground(STOP_FOREGROUND_REMOVE)
    }

    companion object {
        private const val TAG = "CarVitals"
        const val ACTION_START = "com.nathansobotka.car_vitals.START_TRIP"
        const val ACTION_END = "com.nathansobotka.car_vitals.END_TRIP"
        const val EXTRA_ADDRESS = "address"
        const val EXTRA_VEHICLE_ID = "vehicleId"
        const val EXTRA_NAME = "name"
        const val EXTRA_TEST = "isTest"

        const val CHANNEL_TRACKING = "trip_tracking"

        /** Alerts that make a sound: a drive started, or tracking needs a tap. */
        const val CHANNEL_ALERTS = "trip_alerts"
        private const val STARTED_ID = 7003
        private const val STARTED_SHOWN_MS = 2 * 60 * 1000L
        private const val NOTIFICATION_ID = 7001
        private const val PROBLEM_ID = 7002
        private const val SAVE_EVERY_MS = 15_000L
        private const val MAX_TRIP_MS = 8 * 60 * 60 * 1000L
        const val METERS_PER_MILE = 1609.344

        /** Trips shorter than this (sitting in the car) are dropped. */
        const val MIN_TRIP_METERS = 160.0

        /** A last known location older than this is not used for parking. */
        private const val LAST_KNOWN_MAX_AGE_MS = 5 * 60 * 1000L

        @Volatile
        var running = false
            private set

        fun hasLocation(context: Context) =
            context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

        fun startIntent(context: Context, link: Link, isTest: Boolean = false) =
            Intent(context, TripService::class.java)
                .setAction(ACTION_START)
                .putExtra(EXTRA_ADDRESS, link.address)
                .putExtra(EXTRA_VEHICLE_ID, link.vehicleId)
                .putExtra(EXTRA_NAME, link.name)
                .putExtra(EXTRA_TEST, isTest)

        fun endIntent(context: Context) = Intent(context, TripService::class.java).setAction(ACTION_END)

        /** Queues a finished trip (if long enough) and the parking spot. */
        fun record(context: Context, t: ActiveTrip, endedAt: Long, meters: Double, parking: Fix?) {
            if (meters >= MIN_TRIP_METERS) TrackingStore.addTrip(context, t, endedAt, meters)
            if (parking != null && !t.isTest) TrackingStore.addParking(context, t.vehicleId, parking)
            Log.i(TAG, String.format(Locale.US, "Trip ended: %.2f mi%s", meters / METERS_PER_MILE, if (meters < MIN_TRIP_METERS) " (too short, dropped)" else ""))
            TrackingStore.announce(context)
            BackgroundRefresh.run(context)
        }

        /** Ends a trip whose service was killed, from what was saved. */
        fun finishSaved(context: Context) {
            val saved = TrackingStore.active(context) ?: return
            val now = System.currentTimeMillis()
            record(context, saved, now, saved.meters, lastKnownFix(context, now))
            TrackingStore.saveActive(context, null)
        }

        @SuppressLint("MissingPermission")
        fun lastKnownFix(context: Context, now: Long): Fix? {
            if (!hasLocation(context)) return null
            val lm = context.getSystemService(LOCATION_SERVICE) as LocationManager
            val loc = try {
                lm.getLastKnownLocation(LocationManager.GPS_PROVIDER)
                    ?: lm.getLastKnownLocation(LocationManager.FUSED_PROVIDER)
            } catch (e: Exception) {
                null
            } ?: return null
            // Elapsed realtime is immune to the clock being changed.
            val ageMs = (SystemClock.elapsedRealtimeNanos() - loc.elapsedRealtimeNanos) / 1_000_000
            if (ageMs > LAST_KNOWN_MAX_AGE_MS) return null
            return Fix(loc.latitude, loc.longitude, if (loc.hasAccuracy()) loc.accuracy else null, now - ageMs)
        }

        fun ensureChannel(context: Context) {
            val nm = context.getSystemService(NotificationManager::class.java)
            if (nm.getNotificationChannel(CHANNEL_TRACKING) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(CHANNEL_TRACKING, "Trip tracking", NotificationManager.IMPORTANCE_LOW).apply {
                        description = "Shown while a drive is being measured."
                    },
                )
            }
            if (nm.getNotificationChannel(CHANNEL_ALERTS) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(CHANNEL_ALERTS, "Drive alerts", NotificationManager.IMPORTANCE_HIGH).apply {
                        description = "Pops up when a drive starts being tracked, or when tracking needs your tap."
                    },
                )
            }
        }

        /**
         * A pop up alert that tracking started. The quiet ongoing notice stays
         * for the whole drive; this one clears itself after two minutes.
         */
        fun notifyStarted(context: Context, t: ActiveTrip) {
            ensureChannel(context)
            val n = Notification.Builder(context, CHANNEL_ALERTS)
                .setSmallIcon(R.drawable.ic_launcher_monochrome)
                .setContentTitle(if (t.isTest) "Test trip started" else "Tracking your drive")
                .setContentText(if (t.isTest) "Walk or drive, then end it in CarVitals." else "CarVitals is measuring this drive in your ${t.name}.")
                .setContentIntent(openApp(context))
                .setAutoCancel(true)
                .setTimeoutAfter(STARTED_SHOWN_MS)
                .build()
            context.getSystemService(NotificationManager::class.java).notify(STARTED_ID, n)
        }

        private fun openApp(context: Context): PendingIntent =
            PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )

        /** A tap on this starts tracking, for when Android refused to start it. */
        fun notifyTapToStart(context: Context, link: Link) {
            ensureChannel(context)
            val tap = PendingIntent.getForegroundService(
                context, link.vehicleId, startIntent(context, link),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val n = Notification.Builder(context, CHANNEL_ALERTS)
                .setSmallIcon(R.drawable.ic_launcher_monochrome)
                .setContentTitle("Tap to track this drive")
                .setContentText("Android did not let CarVitals start on its own. Set Battery to Unrestricted to fix this.")
                .setStyle(Notification.BigTextStyle().bigText("Android did not let CarVitals start on its own for your ${link.name}. Set CarVitals' Battery to Unrestricted to fix this."))
                .setContentIntent(tap)
                .setAutoCancel(true)
                .build()
            context.getSystemService(NotificationManager::class.java).notify(PROBLEM_ID, n)
        }

        fun notifyProblem(context: Context, title: String, text: String) {
            ensureChannel(context)
            val n = Notification.Builder(context, CHANNEL_ALERTS)
                .setSmallIcon(R.drawable.ic_launcher_monochrome)
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(Notification.BigTextStyle().bigText(text))
                .setContentIntent(openApp(context))
                .setAutoCancel(true)
                .build()
            context.getSystemService(NotificationManager::class.java).notify(PROBLEM_ID, n)
        }

        fun cancelProblem(context: Context) {
            context.getSystemService(NotificationManager::class.java).cancel(PROBLEM_ID)
        }
    }
}
