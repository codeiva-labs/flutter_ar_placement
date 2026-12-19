import ARKit
import Foundation

/// Which real-world surfaces ARKit should look for. Mirrors the Dart `PlaneDetection` wire names.
enum PlaneDetectionMode: String {
  case horizontal
  case vertical
  case both

  var planeDetection: ARWorldTrackingConfiguration.PlaneDetection {
    switch self {
    case .horizontal:
      return [.horizontal]
    case .vertical:
      return [.vertical]
    case .both:
      return [.horizontal, .vertical]
    }
  }

  static func fromWire(_ value: String?) -> PlaneDetectionMode {
    switch value {
    case "horizontal": return .horizontal
    case "vertical": return .vertical
    default: return .both
    }
  }
}

/// Parsed `ArPlacementOptions` sent from Dart in the platform view creation params.
struct ArPlacementOptions {
  let planeDetection: PlaneDetectionMode
  let showPlaneVisualizers: Bool
  /// Uniform model scale.
  let scale: Float
  /// Y-axis rotation in radians.
  let rotationY: Float

  init(
    planeDetection: PlaneDetectionMode = .both,
    showPlaneVisualizers: Bool = true,
    scale: Float = 1,
    rotationY: Float = 0
  ) {
    self.planeDetection = planeDetection
    self.showPlaneVisualizers = showPlaneVisualizers
    self.scale = scale
    self.rotationY = rotationY
  }

  static func fromMap(_ map: [String: Any]?) -> ArPlacementOptions {
    guard let map = map else { return ArPlacementOptions() }
    return ArPlacementOptions(
      planeDetection: PlaneDetectionMode.fromWire(map["planeDetection"] as? String),
      showPlaneVisualizers: (map["showPlaneVisualizers"] as? Bool) ?? true,
      scale: (map["scale"] as? NSNumber)?.floatValue ?? 1,
      rotationY: (map["rotationY"] as? NSNumber)?.floatValue ?? 0
    )
  }
}

/// Parsed creation params for the `dev.codeiva/flutter_ar_placement_view` platform view.
struct ArPlacementCreationParams {
  let controllerId: Int
  let modelPath: String
  let options: ArPlacementOptions

  static func fromArgs(_ args: Any?) -> ArPlacementCreationParams {
    let map = args as? [String: Any] ?? [:]
    return ArPlacementCreationParams(
      controllerId: (map["controllerId"] as? NSNumber)?.intValue ?? 0,
      modelPath: (map["modelPath"] as? String) ?? "",
      options: ArPlacementOptions.fromMap(map["options"] as? [String: Any])
    )
  }
}
