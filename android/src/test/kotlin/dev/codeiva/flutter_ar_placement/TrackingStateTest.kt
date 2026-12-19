package dev.codeiva.flutter_ar_placement

import com.google.ar.core.TrackingState
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

internal class TrackingStateTest {
    @Test
    fun mapsArCoreStatesToWireNames() {
        assertEquals("tracking", trackingStateWire(TrackingState.TRACKING))
        assertEquals("paused", trackingStateWire(TrackingState.PAUSED))
        assertEquals("stopped", trackingStateWire(TrackingState.STOPPED))
    }

    @Test
    fun gateReportsOnlyOnChange() {
        val gate = TrackingStateGate()
        assertTrue(gate.shouldReport("paused", "NONE"))
        assertFalse(gate.shouldReport("paused", "NONE"))
        assertTrue(gate.shouldReport("tracking", null))
        assertFalse(gate.shouldReport("tracking", null))
        // A different reason for the same state is a new thing to report.
        assertTrue(gate.shouldReport("paused", "INSUFFICIENT_FEATURES"))
        assertTrue(gate.shouldReport("paused", "EXCESSIVE_MOTION"))
    }
}
