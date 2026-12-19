package dev.codeiva.flutter_ar_placement

import android.util.Log
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.Lifecycle
import com.google.ar.core.Anchor
import com.google.ar.core.Config
import com.google.ar.core.Frame
import com.google.ar.core.InstantPlacementPoint
import com.google.ar.core.Session
import com.google.ar.core.TrackingState
import io.github.sceneview.ModelLoadState
import io.github.sceneview.SurfaceType
import io.github.sceneview.ar.ARCoreAvailability
import io.github.sceneview.ar.ARPermissionHandler
import io.github.sceneview.ar.ARSceneView
import io.github.sceneview.ar.placementHit
import io.github.sceneview.math.Position
import io.github.sceneview.math.Rotation
import io.github.sceneview.math.Scale
import io.github.sceneview.rememberEngine
import io.github.sceneview.rememberMaterialLoader
import io.github.sceneview.rememberModelLoadState
import io.github.sceneview.rememberModelLoader
import io.github.sceneview.rememberOnGestureListener

private const val TAG = "ArPlacementScreen"

/** Holds the latest ARCore frame without triggering recomposition on every frame. */
private class LatestFrame {
    var frame: Frame? = null
}

/** Holds the live ARCore session without triggering recomposition. */
private class LatestSession {
    var session: Session? = null
}

/**
 * The approximate instant-placement point whose pose was snapshotted into a fixed anchor.
 * Kept so the anchor can move to the true depth once ARCore reports FULL_TRACKING.
 */
private class PendingInstant {
    var point: InstantPlacementPoint? = null
}

/**
 * The AR scene: detects planes, lets the user tap a surface to place the local `.glb`
 * model, and reflects controller state (scale, rotation, reset) coming from Dart.
 */
@Composable
internal fun ArPlacementScreen(
    state: ArPlacementState,
    permissionHandler: ARPermissionHandler?,
    lifecycle: Lifecycle,
    onModelPlaced: () -> Unit,
    onModelCleared: () -> Unit,
    onError: (code: String, message: String?) -> Unit,
    onTrackingStateChanged: (state: String, reason: String?) -> Unit,
    onPlacementMissed: (reason: String) -> Unit,
) {
    val engine = rememberEngine()
    val modelLoader = rememberModelLoader(engine)
    val materialLoader = rememberMaterialLoader(engine)

    val latestFrame = remember { LatestFrame() }
    val latestSession = remember { LatestSession() }
    val pendingInstant = remember { PendingInstant() }
    val trackingGate = remember { TrackingStateGate() }
    var anchor by remember { mutableStateOf<Anchor?>(null) }

    // reset() / clearModel(): drop the placed anchor and go back to scanning.
    LaunchedEffect(state.placementResetToken) {
        if (state.placementResetToken > 0) {
            pendingInstant.point = null
            anchor?.let { runCatching { it.detach() } }
            anchor = null
            onModelCleared()
        }
    }

    DisposableEffect(Unit) {
        onDispose { runCatching { anchor?.detach() } }
    }

    val modelLocation = state.modelPath
    val modelLoadState = rememberModelLoadState(modelLoader = modelLoader, fileLocation = modelLocation)

    LaunchedEffect(modelLoadState) {
        if (modelLoadState is ModelLoadState.Failed) {
            onError("modelLoadFailed", modelLoadState.error.message)
        }
    }

    // TextureSurface (TextureView) rather than the default Surface (SurfaceView):
    // the Compose hierarchy lives inside a Flutter platform view, which Flutter hosts
    // in a texture layer. A SurfaceView punches a hole in the window and is only
    // partially composited there (camera visible in a strip at the top). A TextureView
    // renders inline into the platform view's own buffer, so it fills the view.
    ARSceneView(
        modifier = Modifier.fillMaxSize(),
        surfaceType = SurfaceType.TextureSurface,
        engine = engine,
        modelLoader = modelLoader,
        materialLoader = materialLoader,
        planeFindingMode = state.options.planeDetection.planeFindingMode,
        instantPlacementMode = Config.InstantPlacementMode.LOCAL_Y_UP,
        planeRenderer = state.options.showPlaneVisualizers,
        permissionHandler = permissionHandler,
        lifecycle = lifecycle,
        onSessionUpdated = { _, frame ->
            latestFrame.frame = frame
            // A snapshot anchor from an approximate instant-placement hit sits at the guessed
            // depth (~1 m along the tap ray). Once ARCore knows the true depth, move to it.
            pendingInstant.point?.let { point ->
                if (point.trackingState == TrackingState.STOPPED) {
                    pendingInstant.point = null
                } else if (point.trackingMethod ==
                    InstantPlacementPoint.TrackingMethod.FULL_TRACKING
                ) {
                    pendingInstant.point = null
                    val refined = latestSession.session
                        ?.let { s -> runCatching { s.createAnchor(point.pose) }.getOrNull() }
                    if (refined != null) {
                        val previous = anchor
                        anchor = refined
                        runCatching { previous?.detach() }
                    }
                }
            }
            // Camera tracking state, reported to Dart only on change. Without this a
            // session that never reaches TRACKING (e.g. ARCore VIO failing on the device)
            // is indistinguishable from one where the user simply has not tapped yet:
            // every hit test is dropped silently and the UI waits forever.
            val camera = frame.camera
            val state = trackingStateWire(camera.trackingState)
            val reason = if (camera.trackingState == TrackingState.TRACKING) {
                null
            } else {
                camera.trackingFailureReason.name
            }
            if (trackingGate.shouldReport(state, reason)) {
                onTrackingStateChanged(state, reason)
            }
        },
        onSessionCreated = { session -> latestSession.session = session },
        onSessionResumed = { session -> latestSession.session = session },
        onSessionFailed = { error ->
            Log.e(TAG, "AR session failed", error)
            onError("sessionFailed", error.message)
        },
        onARCoreAvailability = { availability ->
            if (availability != null) {
                onError(availabilityErrorCode(availability), availability.name)
            }
        },
        onCameraPermissionStateChanged = { permissionState ->
            if (permissionState != null) {
                onError("permissionDenied", "Camera permission is required for AR")
            }
        },
        onGestureListener = rememberOnGestureListener(
            onSingleTapConfirmed = { event, node ->
                // Taps on an existing scene node are ignored so the placed model is not
                // duplicated underneath itself.
                if (node == null) {
                    val frame = latestFrame.frame
                    val tracking = frame?.camera?.trackingState
                    val hit = frame?.let { f ->
                        runCatching {
                            placementHit(f, event.x, event.y, instantPlacement = true)
                        }.getOrNull()
                    }
                    val newAnchor = hit?.let { h ->
                        runCatching {
                            val point = h.trackable as? InstantPlacementPoint
                            val approx = point?.trackingMethod ==
                                InstantPlacementPoint.TrackingMethod.SCREENSPACE_WITH_APPROXIMATE_DISTANCE
                            when (AnchorSource.forHit(
                                isInstantPlacement = point != null,
                                isApproximateInstant = approx,
                            )) {
                                // A screen-space instant-placement point re-estimates its pose
                                // every frame from the camera ray; an anchor created from the
                                // point follows it and the model drifts while the phone is
                                // still. Snapshot the pose into a plain world-fixed anchor and
                                // refine it to the true depth once ARCore knows it.
                                AnchorSource.SNAPSHOT -> {
                                    pendingInstant.point = point
                                    val session = latestSession.session
                                    if (session == null) h.createAnchor() else session.createAnchor(h.hitPose)
                                }
                                AnchorSource.DIRECT -> h.createAnchor()
                                AnchorSource.PLANE -> h.createAnchor()
                            }
                        }.getOrNull()
                    }
                    // One line per tap: enough to tell "no frame yet", "not tracking" and
                    // "tracking but nothing under the finger" apart in logcat.
                    Log.i(
                        TAG,
                        "tap x=${event.x} y=${event.y} tracking=$tracking " +
                            "hit=${hit?.trackable?.trackingState} " +
                            "anchored=${newAnchor != null}",
                    )
                    if (newAnchor != null) {
                        runCatching { anchor?.detach() }
                        anchor = newAnchor
                        onModelPlaced()
                    } else {
                        // Never drop a tap silently: the UI needs to be able to say why
                        // nothing appeared instead of leaving the hint up forever.
                        onPlacementMissed(
                            when {
                                frame == null -> "noFrame"
                                tracking != TrackingState.TRACKING -> "notTracking"
                                else -> "noHit"
                            },
                        )
                    }
                }
            },
        ),
    ) {
        anchor?.let { placedAnchor ->
            AnchorNode(anchor = placedAnchor) {
                val ready = modelLoadState as? ModelLoadState.Ready
                if (ready != null) {
                    ModelNode(
                        modelInstance = ready.instance,
                        // Bottom-align the model on the anchor so it sits on the surface.
                        centerOrigin = Position(x = 0f, y = -1f, z = 0f),
                        rotation = Rotation(
                            x = 0f,
                            y = Math.toDegrees(state.rotationY.toDouble()).toFloat(),
                            z = 0f,
                        ),
                        scale = Scale(state.scale),
                    )
                }
            }
        }
    }
}

private fun availabilityErrorCode(availability: ARCoreAvailability): String = when (availability) {
    ARCoreAvailability.Unsupported,
    ARCoreAvailability.NotInstalled,
    ARCoreAvailability.NeedsUpdate -> "unsupported"
    ARCoreAvailability.CheckFailed,
    ARCoreAvailability.SessionFailed -> "sessionFailed"
}
