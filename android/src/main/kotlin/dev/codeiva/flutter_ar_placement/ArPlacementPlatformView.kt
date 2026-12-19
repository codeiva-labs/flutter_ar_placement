package dev.codeiva.flutter_ar_placement

import android.content.Context
import android.view.View
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.createLifecycleAwareWindowRecomposer
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.setViewTreeLifecycleOwner
import androidx.lifecycle.setViewTreeViewModelStoreOwner
import androidx.savedstate.setViewTreeSavedStateRegistryOwner
import io.flutter.plugin.platform.PlatformView

/**
 * Flutter platform view hosting the Compose AR scene (`ARSceneView` from SceneView).
 *
 * The view is driven by controller commands arriving on the plugin's method channel
 * (reset / clearModel / setScale / setRotation / setModel), keyed by `controllerId`.
 */
internal class ArPlacementPlatformView(
    context: Context,
    private val plugin: FlutterArPlacementPlugin,
    params: ArPlacementCreationParams,
) : PlatformView {

    val controllerId: Int = params.controllerId

    private val state = ArPlacementState(params.modelPath, params.options)
    private val composeHost = ArPlacementComposeHostView()

    private val composeView = ComposeView(context)

    init {
        val hostLifecycleOwner = plugin.activityOrNull() as? LifecycleOwner
        val lifecycleOwner: LifecycleOwner = hostLifecycleOwner ?: composeHost

        composeView.setViewTreeLifecycleOwner(lifecycleOwner)
        composeView.setViewTreeSavedStateRegistryOwner(composeHost)
        composeView.setViewTreeViewModelStoreOwner(composeHost)

        // Never let Compose resolve the *window* recomposer: that path walks up to the
        // activity's root view (FlutterView), which has no ViewTreeLifecycleOwner, and
        // throws "ViewTreeLifecycleOwner not found from FlutterView". Create a
        // lifecycle-aware recomposer bound to our own owner and set it explicitly.
        composeView.setParentCompositionContext(
            composeView.createLifecycleAwareWindowRecomposer(
                lifecycle = lifecycleOwner.lifecycle,
            ),
        )

        val handler = plugin.arPermissionHandler
        composeView.setContent {
            ArPlacementScreen(
                state = state,
                permissionHandler = handler,
                lifecycle = lifecycleOwner.lifecycle,
                onModelPlaced = { plugin.sendEvent("onModelPlaced", controllerId) },
                onModelCleared = { plugin.sendEvent("onModelCleared", controllerId) },
                onError = { code, message -> plugin.sendError(controllerId, code, message) },
                onTrackingStateChanged = { state, reason ->
                    plugin.sendEvent(
                        "onTrackingStateChanged",
                        controllerId,
                        mapOf("state" to state, "reason" to reason),
                    )
                },
                onPlacementMissed = { reason ->
                    plugin.sendEvent(
                        "onPlacementMissed",
                        controllerId,
                        mapOf("reason" to reason),
                    )
                },
            )
        }
        plugin.registerView(this)
    }

    override fun getView(): View = composeView

    override fun dispose() {
        plugin.unregisterView(this)
        runCatching { composeView.disposeComposition() }
        composeHost.dispose()
    }

    fun resetPlacement() = state.resetPlacement()

    fun setScale(scale: Double) {
        state.scale = scale.toFloat()
    }

    fun setRotation(rotationY: Double) {
        state.rotationY = rotationY.toFloat()
    }

    fun setModel(modelPath: String) {
        state.modelPath = modelPath
    }
}
