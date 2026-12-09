package com.nathansobotka.car_vitals

import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.UUID

/** A car the app tracks: its Bluetooth address, vehicle id and short name. */
data class Link(val address: String, val vehicleId: Int, val name: String)

/** A drive in progress, saved so a killed service loses little. */
data class ActiveTrip(
    val address: String,
    val vehicleId: Int,
    val name: String,
    val startedAt: Long,
    val meters: Double,
    val isTest: Boolean,
    val savedAt: Long,
)

/**
 * Everything the tracking side keeps between runs. The links and the active
 * trip live in SharedPreferences. Finished trips and parking spots wait in a
 * queue file until Dart has copied them into its database.
 *
 * All methods are synchronized on this object: the receiver, the service and
 * the method channel all run in the app's one process.
 */
object TrackingStore {
    private const val PREFS = "car_vitals_tracking"
    private const val KEY_LINKS = "links"
    private const val KEY_ACTIVE = "active_trip"
    private const val QUEUE_FILE = "tracking_events.json"

    /** Sent inside the app when new events are queued, so an open app imports them. */
    const val ACTION_EVENTS = "com.nathansobotka.car_vitals.TRACKING_EVENTS"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    // Links.

    @Synchronized
    fun setLinks(context: Context, links: List<Link>) {
        val array = JSONArray()
        for (l in links) {
            array.put(JSONObject().put("address", l.address).put("vehicleId", l.vehicleId).put("name", l.name))
        }
        prefs(context).edit().putString(KEY_LINKS, array.toString()).apply()
    }

    @Synchronized
    fun links(context: Context): List<Link> {
        val text = prefs(context).getString(KEY_LINKS, null) ?: return emptyList()
        val array = JSONArray(text)
        return (0 until array.length()).map {
            val o = array.getJSONObject(it)
            Link(o.getString("address"), o.getInt("vehicleId"), o.getString("name"))
        }
    }

    fun linkFor(context: Context, address: String): Link? =
        links(context).firstOrNull { it.address.equals(address, ignoreCase = true) }

    // The active trip.

    @Synchronized
    fun saveActive(context: Context, trip: ActiveTrip?) {
        val editor = prefs(context).edit()
        if (trip == null) {
            editor.remove(KEY_ACTIVE)
        } else {
            editor.putString(
                KEY_ACTIVE,
                JSONObject()
                    .put("address", trip.address)
                    .put("vehicleId", trip.vehicleId)
                    .put("name", trip.name)
                    .put("startedAt", trip.startedAt)
                    .put("meters", trip.meters)
                    .put("isTest", trip.isTest)
                    .put("savedAt", trip.savedAt)
                    .toString(),
            )
        }
        // commit, not apply: this must be on disk before the process can die.
        editor.commit()
    }

    @Synchronized
    fun active(context: Context): ActiveTrip? {
        val text = prefs(context).getString(KEY_ACTIVE, null) ?: return null
        val o = JSONObject(text)
        return ActiveTrip(
            address = o.getString("address"),
            vehicleId = o.getInt("vehicleId"),
            name = o.getString("name"),
            startedAt = o.getLong("startedAt"),
            meters = o.getDouble("meters"),
            isTest = o.optBoolean("isTest", false),
            savedAt = o.optLong("savedAt", o.getLong("startedAt")),
        )
    }

    // The event queue.

    private fun queueFile(context: Context) = File(context.applicationContext.filesDir, QUEUE_FILE)

    private fun readQueue(context: Context): JSONArray {
        val file = queueFile(context)
        if (!file.exists()) return JSONArray()
        return try {
            JSONArray(file.readText())
        } catch (e: Exception) {
            // A damaged file must not stop tracking. Keep a copy to look at.
            file.copyTo(File(file.parentFile, "$QUEUE_FILE.bad"), overwrite = true)
            JSONArray()
        }
    }

    private fun writeQueue(context: Context, queue: JSONArray) {
        val file = queueFile(context)
        val tmp = File(file.parentFile, "$QUEUE_FILE.tmp")
        tmp.writeText(queue.toString())
        if (!tmp.renameTo(file)) {
            file.writeText(queue.toString())
            tmp.delete()
        }
    }

    @Synchronized
    fun addTrip(context: Context, trip: ActiveTrip, endedAt: Long, meters: Double) {
        val queue = readQueue(context)
        queue.put(
            JSONObject()
                .put("type", "trip")
                .put("id", UUID.randomUUID().toString())
                .put("vehicleId", trip.vehicleId)
                .put("startedAt", trip.startedAt)
                .put("endedAt", endedAt)
                .put("meters", meters)
                .put("isTest", trip.isTest),
        )
        writeQueue(context, queue)
    }

    @Synchronized
    fun addParking(context: Context, vehicleId: Int, fix: Fix) {
        val queue = readQueue(context)
        queue.put(
            JSONObject()
                .put("type", "parking")
                .put("id", UUID.randomUUID().toString())
                .put("vehicleId", vehicleId)
                .put("lat", fix.lat)
                .put("lon", fix.lon)
                .put("accuracy", fix.accuracy?.toDouble() ?: JSONObject.NULL)
                .put("at", fix.timeMs),
        )
        writeQueue(context, queue)
    }

    /** Every queued event, as JSON text, oldest first. */
    @Synchronized
    fun events(context: Context): String = readQueue(context).toString()

    /** Removes the events Dart has saved. */
    @Synchronized
    fun ack(context: Context, ids: Set<String>) {
        val queue = readQueue(context)
        val kept = JSONArray()
        for (i in 0 until queue.length()) {
            val o = queue.getJSONObject(i)
            if (o.optString("id") !in ids) kept.put(o)
        }
        writeQueue(context, kept)
    }

    /** Tells an open app that there is something to import. */
    fun announce(context: Context) {
        context.sendBroadcast(Intent(ACTION_EVENTS).setPackage(context.packageName))
    }
}
