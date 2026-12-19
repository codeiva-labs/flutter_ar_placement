package dev.codeiva.flutter_ar_placement

import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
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

    private val lifecycleRegistry = LifecycleRegistry(this).apply {
        currentState = Lifecycle.State.RESUMED
    }

    override val lifecycle: Lifecycle get() = lifecycleRegistry

    override val savedStateRegistry: SavedStateRegistry
        get() = savedStateController.savedStateRegistry

    override val viewModelStore: ViewModelStore get() = store

    init {
        savedStateController.performAttach()
        savedStateController.performRestore(null)
    }

    fun dispose() {
        store.clear()
    }
}
