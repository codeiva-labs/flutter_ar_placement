package dev.codeiva.flutter_ar_placement

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import com.google.ar.core.ArCoreApk
import io.github.sceneview.ar.ARPermissionHandler
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.util.concurrent.ConcurrentHashMap

/**
 * Android implementation of `flutter_ar_placement`: ARCore via SceneView 4.81.0 (Filament).
 *
 * Channel `dev.codeiva/flutter_ar_placement`:
 *  - Dart -> native: `isSupported`, `reset`, `clearModel`, `setScale`, `setRotation`, `setModel`
 *  - native -> Dart: `onModelPlaced`, `onModelCleared`, `onError` (routed by `controllerId`)
 *
 * Platform view `dev.codeiva/flutter_ar_placement_view` hosts the Compose AR scene.
 */
class FlutterArPlacementPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener {

    private var channel: MethodChannel? = null
    private var appContext: Context? = null
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null

    private val mainHandler by lazy { Handler(Looper.getMainLooper()) }
    private val views = ConcurrentHashMap<Int, ArPlacementPlatformView>()

    private var pendingCameraPermissionCallback: ((Boolean) -> Unit)? = null
    private var permissionHandler: PluginArPermissionHandler? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
        binding.platformViewRegistry.registerViewFactory(
            VIEW_TYPE,
            object : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
                override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
                    return ArPlacementPlatformView(
                        context = context,
                        plugin = this@FlutterArPlacementPlugin,
                        params = ArPlacementCreationParams.fromArgs(args),
                    )
                }
            },
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        appContext = null
        views.clear()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> handleIsSupported(result)
            "reset", "clearModel" -> withView(call, result) { it.resetPlacement() }
            "setScale" -> withView(call, result) { view ->
                val scale = call.argument<Number>("scale")?.toDouble() ?: 1.0
                view.setScale(scale)
            }
            "setRotation" -> withView(call, result) { view ->
                val rotation = call.argument<Number>("rotationY")?.toDouble() ?: 0.0
                view.setRotation(rotation)
            }
            "setModel" -> withView(call, result) { view ->
                val modelPath = call.argument<String>("modelPath") ?: ""
                view.setModel(modelPath)
            }
            else -> result.notImplemented()
        }
    }

    private fun withView(
        call: MethodCall,
        result: MethodChannel.Result,
        action: (ArPlacementPlatformView) -> Unit,
    ) {
        val controllerId = call.argument<Number>("controllerId")?.toInt()
        val view = controllerId?.let { views[it] }
        if (view != null) {
            action(view)
        }
        result.success(null)
    }

    private fun handleIsSupported(result: MethodChannel.Result) {
        val context = appContext ?: activity
        if (context == null) {
            result.success(false)
            return
        }
        try {
            ArCoreApk.getInstance().checkAvailabilityAsync(context) { availability ->
                mainHandler.post { result.success(availability.isSupported) }
            }
        } catch (error: Throwable) {
            result.success(false)
        }
    }

    internal fun registerView(view: ArPlacementPlatformView) {
        views[view.controllerId] = view
    }

    internal fun unregisterView(view: ArPlacementPlatformView) {
        views.remove(view.controllerId, view)
    }

    internal fun activityOrNull(): Activity? = activity

    internal fun permissionHandlerOrNull(): PluginArPermissionHandler? = permissionHandler

    internal val arPermissionHandler: ARPermissionHandler =
        DelegatingArPermissionHandler { permissionHandler }

    internal fun sendEvent(method: String, controllerId: Int, extra: Map<String, Any?> = emptyMap()) {
        mainHandler.post {
            val payload = HashMap<String, Any?>(extra.size + 1)
            payload["controllerId"] = controllerId
            payload.putAll(extra)
            channel?.invokeMethod(method, payload)
        }
    }

    internal fun sendError(controllerId: Int, code: String, message: String?) {
        mainHandler.post {
            channel?.invokeMethod(
                "onError",
                mapOf(
                    "controllerId" to controllerId,
                    "code" to code,
                    "message" to message,
                ),
            )
        }
    }

    private fun requestCameraPermission(onResult: (Boolean) -> Unit) {
        val activity = activity
        if (activity == null) {
            onResult(false)
            return
        }
        if (ActivityCompat.checkSelfPermission(activity, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            onResult(true)
            return
        }
        pendingCameraPermissionCallback = onResult
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.CAMERA),
            CAMERA_PERMISSION_REQUEST_CODE,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != CAMERA_PERMISSION_REQUEST_CODE) return false
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        val callback = pendingCameraPermissionCallback
        pendingCameraPermissionCallback = null
        callback?.invoke(granted)
        return true
    }

    // -- ActivityAware -----------------------------------------------------------------------

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachActivity(binding)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachActivity()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachActivity(binding)
    }

    override fun onDetachedFromActivity() {
        detachActivity()
    }

    private fun attachActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        activity = binding.activity
        permissionHandler = PluginArPermissionHandler(binding.activity, ::requestCameraPermission)
        binding.addRequestPermissionsResultListener(this)
    }

    private fun detachActivity() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
        permissionHandler = null
        pendingCameraPermissionCallback = null
    }

    companion object {
        const val CHANNEL = "dev.codeiva/flutter_ar_placement"
        const val VIEW_TYPE = "dev.codeiva/flutter_ar_placement_view"
        private const val CAMERA_PERMISSION_REQUEST_CODE = 4391
    }
}
