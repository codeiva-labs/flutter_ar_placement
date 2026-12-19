package dev.codeiva.flutter_ar_placement

import com.google.ar.core.Config

/** Which surfaces ARCore should track. Mirrors the Dart `PlaneDetection` enum wire names. */
internal enum class PlaneDetectionMode(val wireName: String) {
    HORIZONTAL("horizontal"),
    VERTICAL("vertical"),
    HORIZONTAL_AND_VERTICAL("both");

    val planeFindingMode: Config.PlaneFindingMode
        get() = when (this) {
            HORIZONTAL -> Config.PlaneFindingMode.HORIZONTAL
            VERTICAL -> Config.PlaneFindingMode.VERTICAL
            HORIZONTAL_AND_VERTICAL -> Config.PlaneFindingMode.HORIZONTAL_AND_VERTICAL
        }

    companion object {
        fun fromWire(value: String?): PlaneDetectionMode = when (value) {
            "horizontal" -> HORIZONTAL
            "vertical" -> VERTICAL
            else -> HORIZONTAL_AND_VERTICAL
        }
    }
}

/** Parsed `ArPlacementOptions` map sent from Dart in the platform view creation params. */
internal data class ArPlacementOptions(
    val planeDetection: PlaneDetectionMode = PlaneDetectionMode.HORIZONTAL_AND_VERTICAL,
    val showPlaneVisualizers: Boolean = true,
    val scale: Float = 1f,
    val rotationY: Float = 0f,
    val mode: PlacementMode = PlacementMode.PLANE,
    /** Local file path of the reference image to track (the printed card face). */
    val targetImagePath: String? = null,
    /** Physical width of the printed target image, in metres. */
    val targetImageWidthM: Float? = null,
) {
    companion object {
        fun fromMap(map: Map<*, *>?): ArPlacementOptions {
            if (map == null) return ArPlacementOptions()
            val plane = PlaneDetectionMode.fromWire(map["planeDetection"] as? String)
            val showPlanes = map["showPlaneVisualizers"] as? Boolean ?: true
            val scale = (map["scale"] as? Number)?.toFloat() ?: 1f
            val rotationY = (map["rotationY"] as? Number)?.toFloat() ?: 0f
            val mode = PlacementMode.fromWire(map["mode"] as? String)
            val targetImagePath = (map["targetImagePath"] as? String)?.takeIf { it.isNotBlank() }
            val targetImageWidthM = (map["targetImageWidthM"] as? Number)?.toFloat()
            return ArPlacementOptions(
                planeDetection = plane,
                showPlaneVisualizers = showPlanes,
                scale = scale,
                rotationY = rotationY,
                mode = mode,
                targetImagePath = targetImagePath,
                targetImageWidthM = targetImageWidthM,
            )
        }
    }
}

/** Parsed creation params for the `dev.codeiva/flutter_ar_placement_view` platform view. */
internal data class ArPlacementCreationParams(
    val controllerId: Int,
    val modelPath: String,
    val options: ArPlacementOptions,
) {
    companion object {
        fun fromArgs(args: Any?): ArPlacementCreationParams {
            val map = args as? Map<*, *> ?: emptyMap<String, Any?>()
            val controllerId = (map["controllerId"] as? Number)?.toInt() ?: 0
            val modelPath = map["modelPath"] as? String ?: ""
            val options = ArPlacementOptions.fromMap(map["options"] as? Map<*, *>)
            return ArPlacementCreationParams(controllerId, modelPath, options)
        }
    }
}
