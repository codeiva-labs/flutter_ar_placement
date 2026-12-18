import Flutter
import UIKit

/// Stage 1 scaffold: registers the control channel
/// `dev.codeiva/flutter_ar_placement` and answers the Dart API.
///
/// Stage 3 adds the ARKit/RealityKit platform view
/// (`dev.codeiva/flutter_ar_placement_view`), plane detection and local GLB
/// loading, and replaces the stubs below.
public class FlutterArPlacementPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "dev.codeiva/flutter_ar_placement",
      binaryMessenger: registrar.messenger()
    )
    let instance = FlutterArPlacementPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isSupported":
      // TODO(stage 3): ARWorldTrackingConfiguration.isSupported.
      result(false)
    case "reset", "clearModel", "setScale", "setRotation", "setModel":
      // TODO(stage 3): forward to the view registered for call.arguments["controllerId"].
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
