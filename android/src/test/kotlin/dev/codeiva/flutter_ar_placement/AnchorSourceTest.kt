package dev.codeiva.flutter_ar_placement

import kotlin.test.Test
import kotlin.test.assertEquals

internal class AnchorSourceTest {
    @Test
    fun planeHitsAnchorDirectly() {
        assertEquals(AnchorSource.PLANE, AnchorSource.forHit(isInstantPlacement = false, isApproximateInstant = false))
    }

    @Test
    fun approximateInstantPlacementIsSnapshotted() {
        assertEquals(
            AnchorSource.SNAPSHOT,
            AnchorSource.forHit(isInstantPlacement = true, isApproximateInstant = true),
        )
    }

    @Test
    fun fullyTrackedInstantPlacementAnchorsDirectly() {
        assertEquals(
            AnchorSource.DIRECT,
            AnchorSource.forHit(isInstantPlacement = true, isApproximateInstant = false),
        )
    }
}
