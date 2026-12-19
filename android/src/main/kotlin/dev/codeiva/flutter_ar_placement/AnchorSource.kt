package dev.codeiva.flutter_ar_placement

/**
 * How a tap's [com.google.ar.core.HitResult] should become an anchor.
 *
 * ARCore's instant-placement points are *screen-space* while the depth is still approximate:
 * their pose is re-estimated every frame from the current camera ray, and an anchor created
 * from the point (`point.createAnchor(pose)`) follows that refinement. Anchoring the model to
 * it makes the model swim around the tap point even while the phone is held still.
 *
 * A plain `session.createAnchor(hitPose)` snapshot does not follow the point: it is a normal
 * world-fixed anchor and only moves for ARCore's world-origin corrections.
 */
internal enum class AnchorSource {
    /** A real plane hit — anchor directly from the hit result (accurate, stable). */
    PLANE,

    /** An approximate instant-placement hit — snapshot the pose into a fixed session anchor. */
    SNAPSHOT,

    /** An instant-placement hit that is already fully tracked — anchor directly from the hit. */
    DIRECT;

    companion object {
        fun forHit(isInstantPlacement: Boolean, isApproximateInstant: Boolean): AnchorSource = when {
            !isInstantPlacement -> PLANE
            isApproximateInstant -> SNAPSHOT
            else -> DIRECT
        }
    }
}
