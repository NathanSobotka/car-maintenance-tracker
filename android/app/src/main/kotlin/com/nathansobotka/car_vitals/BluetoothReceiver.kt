package com.nathansobotka.car_vitals

import android.bluetooth.BluetoothDevice
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * Starts and ends drives when the phone connects to or disconnects from a
 * linked car's Bluetooth. ACL connect and disconnect are exempt from Android's
 * limits on manifest receivers, so this works with the app closed.
 */
class BluetoothReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val device: BluetoothDevice? = if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE, BluetoothDevice::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE)
        }
        val address = device?.address ?: return
        val link = TrackingStore.linkFor(context, address) ?: return

        when (intent.action) {
            BluetoothDevice.ACTION_ACL_CONNECTED -> start(context, link)
            BluetoothDevice.ACTION_ACL_DISCONNECTED -> end(context, link)
        }
    }

    private fun start(context: Context, link: Link) {
        // A trip left over from a service that was killed before the last
        // disconnect: close it before starting a new one.
        val saved = TrackingStore.active(context)
        if (saved != null && !TripService.running) TripService.finishSaved(context)
        try {
            context.startForegroundService(TripService.startIntent(context, link))
            TripService.cancelProblem(context)
        } catch (e: Exception) {
            // ForegroundServiceStartNotAllowedException (Android 12 and newer)
            // or a SecurityException: ask for a tap instead.
            Log.w(TAG, "Could not start tracking from the background: $e")
            TripService.notifyTapToStart(context, link)
        }
    }

    private fun end(context: Context, link: Link) {
        val saved = TrackingStore.active(context)
        if (saved == null || !saved.address.equals(link.address, ignoreCase = true)) {
            TripService.cancelProblem(context) // the "tap to track" note is stale now
            return
        }
        if (TripService.running) {
            try {
                context.startService(TripService.endIntent(context))
                return
            } catch (e: Exception) {
                Log.w(TAG, "Could not reach the trip service: $e")
            }
        }
        TripService.finishSaved(context)
    }

    companion object {
        private const val TAG = "CarVitals"
    }
}
