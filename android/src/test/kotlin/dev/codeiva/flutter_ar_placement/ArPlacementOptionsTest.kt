package dev.codeiva.flutter_ar_placement

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

internal class ArPlacementOptionsTest {
    @Test
    fun planeDetectionWireNamesRoundTrip() {
        assertEquals(PlaneDetectionMode.HORIZONTAL, PlaneDetectionMode.fromWire("horizontal"))
        assertEquals(PlaneDetectionMode.VERTICAL, PlaneDetectionMode.fromWire("vertical"))
        assertEquals(
            PlaneDetectionMode.HORIZONTAL_AND_VERTICAL,
            PlaneDetectionMode.fromWire("both"),
        )
        // Unknown/null falls back to both surfaces.
        assertEquals(
            PlaneDetectionMode.HORIZONTAL_AND_VERTICAL,
            PlaneDetectionMode.fromWire(null),
        )
    }

    @Test
    fun creationParamsParseDartPayload() {
        val params = ArPlacementCreationParams.fromArgs(
            mapOf(
                "controllerId" to 7,
                "modelPath" to "/data/user/0/app/cache/model.glb",
                "options" to mapOf(
                    "planeDetection" to "horizontal",
                    "showPlaneVisualizers" to false,
                    "scale" to 0.25,
                    "rotationY" to 1.5,
                ),
            ),
        )

        assertEquals(7, params.controllerId)
        assertEquals("/data/user/0/app/cache/model.glb", params.modelPath)
        assertEquals(PlaneDetectionMode.HORIZONTAL, params.options.planeDetection)
        assertFalse(params.options.showPlaneVisualizers)
        assertEquals(0.25f, params.options.scale)
        assertEquals(1.5f, params.options.rotationY)
    }

    @Test
    fun creationParamsDefaultSafely() {
        val params = ArPlacementCreationParams.fromArgs(null)

        assertEquals(0, params.controllerId)
        assertEquals("", params.modelPath)
        assertTrue(params.options.showPlaneVisualizers)
        assertEquals(1f, params.options.scale)
        assertEquals(0f, params.options.rotationY)
        assertEquals(
            PlaneDetectionMode.HORIZONTAL_AND_VERTICAL,
            params.options.planeDetection,
        )
    }
}
