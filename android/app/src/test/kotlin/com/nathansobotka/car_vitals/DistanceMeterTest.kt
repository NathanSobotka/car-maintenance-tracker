package com.nathansobotka.car_vitals

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class DistanceMeterTest {
    // About 111,195 m per degree of latitude.
    private val metersPerDegree = 111_195.0

    private fun north(meters: Double) = meters / metersPerDegree

    private fun fix(northMeters: Double, seconds: Long, accuracy: Float? = 5f) =
        Fix(40.0 + north(northMeters), -75.0, accuracy, seconds * 1000)

    @Test
    fun knownDistance() {
        // One degree of latitude.
        val d = DistanceMeter.distanceMeters(40.0, -75.0, 41.0, -75.0)
        assertEquals(metersPerDegree, d, 50.0)
    }

    @Test
    fun steadyDriveCountsFully() {
        val m = DistanceMeter()
        // 15 m/s (34 mph) for 10 minutes, one fix a second.
        for (s in 0L..600L) m.add(fix(s * 15.0, s))
        assertEquals(9000.0, m.meters, 30.0)
    }

    @Test
    fun slowStreetStillCounts() {
        val m = DistanceMeter()
        // 3 m/s, under the 8 m step: each step is skipped, then counted from the anchor.
        for (s in 0L..300L) m.add(fix(s * 3.0, s))
        // At most one step (8 m) can be left over at the end.
        assertEquals(900.0, m.meters, 9.0)
    }

    @Test
    fun jitterWhileStoppedAddsNothing() {
        val m = DistanceMeter()
        m.add(fix(0.0, 0, 6f))
        // Wanders up to 5 m either way with 6 m accuracy for 5 minutes.
        for (s in 1L..300L) m.add(fix(if (s % 2 == 0L) 5.0 else -5.0, s, 6f))
        assertEquals(0.0, m.meters, 0.001)
    }

    @Test
    fun poorFixesAreSkipped() {
        val m = DistanceMeter()
        m.add(fix(0.0, 0))
        assertFalse(m.add(fix(500.0, 30, 80f)))
        assertEquals(0.0, m.meters, 0.001)
        assertTrue(m.add(fix(450.0, 40)))
        assertEquals(450.0, m.meters, 1.0)
    }

    @Test
    fun impossibleJumpIsDropped() {
        val m = DistanceMeter()
        m.add(fix(0.0, 0))
        // 5 km in 2 seconds.
        assertFalse(m.add(fix(5000.0, 2)))
        assertTrue(m.add(fix(30.0, 3)))
        assertEquals(30.0, m.meters, 1.0)
    }

    @Test
    fun unknownAccuracyIsAccepted() {
        val m = DistanceMeter()
        m.add(fix(0.0, 0, null))
        assertTrue(m.add(fix(100.0, 10, null)))
        assertEquals(100.0, m.meters, 1.0)
    }

    @Test
    fun resumesFromSavedDistance() {
        val m = DistanceMeter(startMeters = 1234.0)
        m.add(fix(0.0, 0))
        m.add(fix(100.0, 10))
        assertEquals(1334.0, m.meters, 1.0)
    }

    @Test
    fun parkingSpotIsTheBestRecentFix() {
        val m = DistanceMeter()
        m.add(fix(0.0, 0, 4f)) // too old by the end
        m.add(fix(100.0, 200, 12f))
        m.add(fix(110.0, 230, 6f)) // the best recent one
        m.add(fix(115.0, 260, 25f)) // last, but poor (inside a garage)
        val spot = m.parkingFix(260_000)!!
        assertEquals(6f, spot.accuracy)
    }

    @Test
    fun noParkingSpotWithoutRecentFixes() {
        val m = DistanceMeter()
        m.add(fix(0.0, 0))
        assertNull(m.parkingFix(10 * 60 * 1000L))
    }
}
