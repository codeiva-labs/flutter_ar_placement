package dev.codeiva.flutter_ar_placement

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

internal class PlacementModeTest {
    @Test
    fun defaultsToPlane() {
        assertEquals(PlacementMode.PLANE, PlacementMode.fromWire(null))
        assertEquals(PlacementMode.PLANE, PlacementMode.fromWire("plane"))
        assertEquals(PlacementMode.PLANE, PlacementMode.fromWire("nonsense"))
    }

    @Test
    fun parsesImageMode() {
        assertEquals(PlacementMode.IMAGE, PlacementMode.fromWire("image"))
    }

    @Test
    fun optionsParseImageTarget() {
        val options = ArPlacementOptions.fromMap(
            mapOf(
                "mode" to "image",
                "targetImagePath" to "/data/card.png",
                "targetImageWidthM" to 0.063,
            ),
        )
        assertEquals(PlacementMode.IMAGE, options.mode)
        assertEquals("/data/card.png", options.targetImagePath)
        assertEquals(0.063f, options.targetImageWidthM)
    }

    @Test
    fun blankTargetPathBecomesNull() {
        val options = ArPlacementOptions.fromMap(mapOf("mode" to "image", "targetImagePath" to "  "))
        assertNull(options.targetImagePath)
    }
}
