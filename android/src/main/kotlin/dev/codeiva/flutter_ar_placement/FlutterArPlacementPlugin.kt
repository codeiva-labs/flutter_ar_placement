package dev.codeiva.flutter_ar_placement

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Stage 1 scaffold: registers the control channel
 * `dev.codeiva/flutter_ar_placement` and answers the Dart API.
 *
 * Stage 2 adds the ARCore/SceneView platform view
 * (`dev.codeiva/flutter_ar_placement_view`), plane detection and local GLB
 * loading, and replaces the stubs below.
 */
class FlutterArPlacementPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            // TODO(stage 2): ARCore availability check via ArCoreApk.getInstance().
            "isSupported" -> result.success(false)
            // TODO(stage 2): forward to the ArPlacementView registered for call.argument("controllerId").
            "reset", "clearModel", "setScale", "setRotation", "setModel" ->
                result.success(null)
            else -> result.notImplemented()
        }
    }

    companion object {
        const val CHANNEL = "dev.codeiva/flutter_ar_placement"
        const val VIEW_TYPE = "dev.codeiva/flutter_ar_placement_view"
    }
}
