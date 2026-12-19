package dev.codeiva.flutter_ar_placement

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/**
 * Compose-observable state for one platform view instance. Controller commands from Dart
 * arrive on the Android main thread (method channel handler) and mutate this state; the
 * composition reacts to it.
 */
internal class ArPlacementState(
    initialModelPath: String,
    options: ArPlacementOptions,
) {
    var modelPath by mutableStateOf(initialModelPath)
    var scale by mutableStateOf(options.scale)
    /** Y-axis rotation in radians (Dart API); converted to degrees for SceneView. */
    var rotationY by mutableStateOf(options.rotationY)
    /** Incremented to ask the composition to drop the current placement (reset/clearModel). */
    var placementResetToken by mutableIntStateOf(0)

    val options: ArPlacementOptions = options

    fun resetPlacement() {
        placementResetToken += 1
    }
}
