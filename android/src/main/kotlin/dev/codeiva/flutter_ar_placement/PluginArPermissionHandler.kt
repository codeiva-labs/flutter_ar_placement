package dev.codeiva.flutter_ar_placement

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.ar.core.ArCoreApk
import io.github.sceneview.ar.ARPermissionHandler

/**
 * [ARPermissionHandler] for a Flutter host activity.
 *
 * SceneView's default handler needs a [androidx.activity.ComponentActivity]; a Flutter app's
 * `FlutterActivity` is a plain `Activity` (it implements `LifecycleOwner` only), so the plugin
 * supplies this one, backed by Flutter's `ActivityAware` permission plumbing.
 */
internal class PluginArPermissionHandler(
    private val activity: android.app.Activity,
    private val requestPermissions: ((onResult: (Boolean) -> Unit) -> Unit),
) : ARPermissionHandler {

    override fun hasCameraPermission(): Boolean =
        ContextCompat.checkSelfPermission(activity, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED

    override fun requestCameraPermission(onResult: (granted: Boolean) -> Unit) {
        requestPermissions(onResult)
    }

    /** Inverted semantics in SceneView's interface: `true` = Android recommends NO rationale. */
    override fun shouldShowPermissionRationale(): Boolean =
        !ActivityCompat.shouldShowRequestPermissionRationale(activity, Manifest.permission.CAMERA)

    override fun openAppSettings() {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", activity.packageName, null),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        activity.startActivity(intent)
    }

    override fun checkARCoreAvailability(): ArCoreApk.Availability =
        ArCoreApk.getInstance().checkAvailability(activity)

    override fun requestARCoreInstall(userRequestedInstall: Boolean): Boolean =
        ArCoreApk.getInstance().requestInstall(activity, userRequestedInstall) ==
            ArCoreApk.InstallStatus.INSTALL_REQUESTED
}
