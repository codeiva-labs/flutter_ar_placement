package dev.codeiva.flutter_ar_placement

import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleRegistry
import androidx.lifecycle.ViewModelStore
import androidx.lifecycle.ViewModelStoreOwner
import androidx.savedstate.SavedStateRegistry
import androidx.savedstate.SavedStateRegistryController
import androidx.savedstate.SavedStateRegistryOwner

/**
 * Minimal ViewTree owners for the plugin's ComposeView.
 *
 * ComposeView requires a `ViewTreeLifecycleOwner` and a `ViewTreeSavedStateRegistryOwner`
 * on its view tree. Flutter's `FlutterActivity` provides a `LifecycleOwner` but is not a
 * `SavedStateRegistryOwner`, so the plugin supplies this holder for the saved state registry
 * and view model store (plus a RESUMED lifecycle fallback when no host lifecycle is available).
 */
internal class ArPlacementComposeHostView : ViewModelStoreOwner, SavedStateRegistryOwner {

    private val savedStateController = SavedStateRegistryController.create(this)
    private val store = ViewModelStore()

    private val lifecycleRegistry = LifecycleRegistry(this)

    override val lifecycle: Lifecycle get() = lifecycleRegistry

    override val savedStateRegistry: SavedStateRegistry
        get() = savedStateController.savedStateRegistry

    override val viewModelStore: ViewModelStore get() = store

    init {
        // performAttach() requires the owner's lifecycle to still be INITIALIZED
        // (SavedStateRegistryImpl.performAttach throws "Restarter must be created
        // only during owner's initialization stage" otherwise), so move to RESUMED
        // only after attach + restore.
        savedStateController.performAttach()
        savedStateController.performRestore(null)
        lifecycleRegistry.currentState = Lifecycle.State.RESUMED
    }

    fun dispose() {
        runCatching { lifecycleRegistry.currentState = Lifecycle.State.DESTROYED }
        store.clear()
    }
}
