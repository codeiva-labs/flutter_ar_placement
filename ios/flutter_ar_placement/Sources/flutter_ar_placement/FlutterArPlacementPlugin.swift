import ARKit
import Flutter
import UIKit

/// iOS implementation of `flutter_ar_placement`: ARKit (`ARSCNView`) with local `.glb` models
/// loaded through GLTFSceneKit.
///
/// Channel `dev.codeiva/flutter_ar_placement`:
///  - Dart -> native: `isSupported`, `reset`, `clearModel`, `setScale`, `setRotation`, `setModel`
///  - native -> Dart: `onModelPlaced`, `onModelCleared`, `onError` (routed by `controllerId`)
///
/// Platform view `dev.codeiva/flutter_ar_placement_view` hosts the AR scene.
public class FlutterArPlacementPlugin: NSObject, FlutterPlugin, FlutterPlatformViewFactory {
  static let channelName = "dev.codeiva/flutter_ar_placement"
  static let viewType = "dev.codeiva/flutter_ar_placement_view"

  private var channel: FlutterMethodChannel?
  private final class WeakView {
    weak var value: ArPlacementPlatformView?
    init(_ value: ArPlacementPlatformView) { self.value = value }
  }

  private var views: [Int: WeakView] = [:]

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = FlutterArPlacementPlugin()
    instance.channel = channel
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.register(instance, withId: viewType)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isSupported":
      result(ARWorldTrackingConfiguration.isSupported)
    case "reset", "clearModel":
      withView(call) { $0.resetPlacement() }
      result(nil)
    case "setScale":
      let args = call.arguments as? [String: Any]
      let scale = (args?["scale"] as? NSNumber)?.floatValue ?? 1
      withView(call) { $0.setScale(scale) }
      result(nil)
    case "setRotation":
      let args = call.arguments as? [String: Any]
      let radians = (args?["rotationY"] as? NSNumber)?.floatValue ?? 0
      withView(call) { $0.setRotation(radians) }
      result(nil)
    case "setModel":
      let args = call.arguments as? [String: Any]
      let modelPath = (args?["modelPath"] as? String) ?? ""
      withView(call) { $0.setModel(modelPath) }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func withView(_ call: FlutterMethodCall, action: @escaping (ArPlacementPlatformView) -> Void) {
    let args = call.arguments as? [String: Any]
    guard let controllerId = (args?["controllerId"] as? NSNumber)?.intValue else { return }
    guard let view = views[controllerId]?.value else { return }
    DispatchQueue.main.async {
      action(view)
    }
  }

  private func sendEvent(_ method: String, controllerId: Int) {
    DispatchQueue.main.async { [weak self] in
      self?.channel?.invokeMethod(method, arguments: ["controllerId": controllerId])
    }
  }

  private func sendEvent(_ method: String, controllerId: Int, extra: [String: Any]) {
    DispatchQueue.main.async { [weak self] in
      var args: [String: Any] = ["controllerId": controllerId]
      args.merge(extra) { _, new in new }
      self?.channel?.invokeMethod(method, arguments: args)
    }
  }

  private func sendError(controllerId: Int, code: String, message: String?) {
    DispatchQueue.main.async { [weak self] in
      self?.channel?.invokeMethod(
        "onError",
        arguments: [
          "controllerId": controllerId,
          "code": code,
          "message": message ?? NSNull(),
        ]
      )
    }
  }

  // MARK: - FlutterPlatformViewFactory

  public func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  public func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    let params = ArPlacementCreationParams.fromArgs(args)
    let controllerId = params.controllerId
    let view = ArPlacementPlatformView(
      frame: frame,
      params: params,
      onPlaced: { [weak self] in self?.sendEvent("onModelPlaced", controllerId: controllerId) },
      onCleared: { [weak self] in self?.sendEvent("onModelCleared", controllerId: controllerId) },
      onError: { [weak self] code, message in
        self?.sendError(controllerId: controllerId, code: code, message: message)
      },
      onTrackingChanged: { [weak self] state, reason in
        self?.sendEvent(
          "onTrackingStateChanged",
          controllerId: controllerId,
          extra: ["state": state, "reason": reason ?? NSNull()]
        )
      },
      onPlacementMissed: { [weak self] reason in
        self?.sendEvent(
          "onPlacementMissed",
          controllerId: controllerId,
          extra: ["reason": reason]
        )
      }
    )
    views[controllerId] = WeakView(view)
    return view
  }
}
