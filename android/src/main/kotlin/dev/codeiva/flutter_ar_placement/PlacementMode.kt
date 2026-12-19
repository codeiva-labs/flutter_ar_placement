package dev.codeiva.flutter_ar_placement

/**
 * Model placement strategies.
 *
 * - [PLANE] — tap a detected surface to place the model (original behaviour).
 * - [IMAGE] — the model is pinned to a registered reference image (a printed
 *   card): no tap, no world anchor. The image's pose is re-derived by ARCore /
 *   ARKit on every frame it is seen, so the model follows the card even on a
 *   device whose visual-inertial tracking drifts.
 */
internal enum class PlacementMode(val wireName: String) {
    PLANE("plane"),
    IMAGE("image");

    companion object {
        fun fromWire(value: String?): PlacementMode = when (value) {
            "image" -> IMAGE
            else -> PLANE
        }
    }
}
