package com.nathansobotka.car_vitals

import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin
import kotlin.math.sqrt

/** One GPS fix. [accuracy] is the 68% radius in meters, or null if unknown. */
data class Fix(
    val lat: Double,
    val lon: Double,
    val accuracy: Float?,
    val timeMs: Long,
)

/**
 * Adds up the distance of a drive from GPS fixes (DESIGN.md, Phase 7 build
 * design). Plain Kotlin, so it is unit tested without a phone.
 *
 * Distance is measured from an anchor. The anchor only moves when a fix is
 * clearly away from it, so jitter while stopped adds nothing, and on a slow
 * street the distance still counts once it clears the threshold.
 */
class DistanceMeter(startMeters: Double = 0.0) {
    var meters: Double = startMeters
        private set

    private var anchor: Fix? = null

    /** Recent good fixes, for picking the parking spot. */
    private val recent = ArrayDeque<Fix>()

    /** Feeds one fix. Returns true when it moved the distance on. */
    fun add(fix: Fix): Boolean {
        val acc = fix.accuracy
        if (acc != null && acc > MAX_ACCURACY_M) return false
        remember(fix)
        val a = anchor
        if (a == null) {
            anchor = fix
            return false
        }
        val d = distanceMeters(a.lat, a.lon, fix.lat, fix.lon)
        val seconds = (fix.timeMs - a.timeMs) / 1000.0
        if (seconds > 0 && d / seconds > MAX_SPEED_MPS) return false // a bad fix
        val threshold = max(MIN_STEP_M, ((a.accuracy ?: 0f) + (acc ?: 0f)) / 2.0)
        if (d < threshold) return false
        meters += d
        anchor = fix
        return true
    }

    private fun remember(fix: Fix) {
        recent.addLast(fix)
        while (recent.isNotEmpty() && fix.timeMs - recent.first().timeMs > PARKING_WINDOW_MS) {
            recent.removeFirst()
        }
    }

    /** The best fix from the last two minutes before [nowMs], or null. */
    fun parkingFix(nowMs: Long): Fix? =
        recent.filter { nowMs - it.timeMs <= PARKING_WINDOW_MS }
            .minByOrNull { it.accuracy ?: Float.MAX_VALUE }

    companion object {
        const val MAX_ACCURACY_M = 30f
        const val MIN_STEP_M = 8.0
        const val MAX_SPEED_MPS = 70.0
        const val PARKING_WINDOW_MS = 2 * 60 * 1000L

        /** Great circle distance, in meters. */
        fun distanceMeters(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Double {
            val r = 6_371_008.8
            val p1 = Math.toRadians(lat1)
            val p2 = Math.toRadians(lat2)
            val dp = p2 - p1
            val dl = Math.toRadians(lon2 - lon1)
            val h = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
            return 2 * r * asin(sqrt(h.coerceIn(0.0, 1.0)))
        }
    }
}
