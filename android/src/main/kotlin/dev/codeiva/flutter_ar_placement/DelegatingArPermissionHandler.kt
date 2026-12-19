package dev.codeiva.flutter_ar_placement

import com.google.ar.core.ArCoreApk
import io.github.sceneview.ar.ARPermissionHandler

/**
 * Forwards [ARPermissionHandler] calls to the plugin's activity-backed handler, resolved at
 * call time. Lets a platform view capture the handler once in its composition even if the
 * plugin attaches to the Flutter activity after the view is created.
 */
internal class DelegatingArPermissionHandler(
    private val delegate: () -> PluginArPermissionHandler?,
) : ARPermissionHandler {

    override fun hasCameraPermission(): Boolean =
        delegate()?.hasCameraPermission() ?: false

    override fun requestCameraPermission(onResult: (granted: Boolean) -> Unit) {
        val handler = delegate()
        if (handler == null) onResult(false) else handler.requestCameraPermission(onResult)
    }

    override fun shouldShowPermissionRationale(): Boolean =
        delegate()?.shouldShowPermissionRationale() ?: false

    override fun openAppSettings() {
        delegate()?.openAppSettings()
    }

    override fun checkARCoreAvailability(): ArCoreApk.Availability =
        delegate()?.checkARCoreAvailability() ?: ArCoreApk.Availability.UNKNOWN_ERROR

    override fun requestARCoreInstall(userRequestedInstall: Boolean): Boolean =
        delegate()?.requestARCoreInstall(userRequestedInstall) ?: false
}
