import ARKit
import AVFoundation
import Flutter
import GLTFSceneKit
import SceneKit
import simd
import UIKit

/// Container view used to observe when the platform view enters/leaves a window so the
/// AR session runs only while visible.
final class ArPlacementContainerView: UIView {
  var onWindowVisibilityChanged: ((Bool) -> Void)?

  override func didMoveToWindow() {
    super.didMoveToWindow()
    onWindowVisibilityChanged?(window != nil)
  }
}

/// Flutter platform view hosting an ARKit session (`ARSCNView`) that places a local `.glb`
/// model on a detected plane.
///
/// Controller commands arrive from Dart via the plugin's method channel (routed by
/// `controllerId`); events (`onModelPlaced`, `onModelCleared`, `onError`) are sent back.
final class ArPlacementPlatformView: NSObject, FlutterPlatformView, ARSCNViewDelegate, ARSessionDelegate {
  private static let placementAnchorName = "dev.codeiva.flutter_ar_placement.placement"

  private let containerView = ArPlacementContainerView()
  private let sceneView = ARSCNView(frame: .zero)
  private let options: ArPlacementOptions
  private let onPlaced: () -> Void
  private let onCleared: () -> Void
  private let onError: (String, String?) -> Void
  private let onTrackingChanged: (String, String?) -> Void
  private let onPlacementMissed: (String) -> Void
  private var lastTrackingWire: String?

  private var modelPath: String
  private var modelRootNode: SCNNode?
  private var placedAnchor: ARAnchor?
  private var placedNode: SCNNode?
  /// Image mode: the ARImageAnchor's node currently carrying the model.
  private var imageAnchorNode: SCNNode?
  private var planeNodes: [UUID: SCNNode] = [:]

  private var modelScale: Float
  private var rotationY: Float

  private var isSessionRunning = false
  private var pendingStart = false

  init(
    frame: CGRect,
    params: ArPlacementCreationParams,
    onPlaced: @escaping () -> Void,
    onCleared: @escaping () -> Void,
    onError: @escaping (String, String?) -> Void,
    onTrackingChanged: @escaping (String, String?) -> Void,
    onPlacementMissed: @escaping (String) -> Void
  ) {
    self.options = params.options
    self.modelPath = params.modelPath
    self.modelScale = params.options.scale
    self.rotationY = params.options.rotationY
    self.onPlaced = onPlaced
    self.onCleared = onCleared
    self.onError = onError
    self.onTrackingChanged = onTrackingChanged
    self.onPlacementMissed = onPlacementMissed
    super.init()

    containerView.frame = frame
    containerView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    containerView.backgroundColor = .black

    sceneView.frame = containerView.bounds
    sceneView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    sceneView.automaticallyUpdatesLighting = true
    sceneView.delegate = self
    sceneView.session.delegate = self
    containerView.addSubview(sceneView)

    let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
    sceneView.addGestureRecognizer(tapGesture)

    containerView.onWindowVisibilityChanged = { [weak self] visible in
      if visible {
        self?.startSessionIfNeeded()
      } else {
        self?.pauseSession()
      }
    }

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(appDidEnterBackground),
      name: UIApplication.didEnterBackgroundNotification,
      object: nil
    )
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(appWillEnterForeground),
      name: UIApplication.willEnterForegroundNotification,
      object: nil
    )

    loadModelIfNeeded()
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
    sceneView.session.pause()
  }

  func view() -> UIView {
    containerView
  }

  // MARK: - Controller commands

  func resetPlacement() {
    clearPlacement(notify: true)
  }

  func setScale(_ scale: Float) {
    modelScale = scale
    applyTransformToModel()
  }

  func setRotation(_ radians: Float) {
    rotationY = radians
    applyTransformToModel()
  }

  func setModel(_ path: String) {
    modelPath = path
    modelRootNode?.removeFromParentNode()
    modelRootNode = nil
    loadModelIfNeeded()
  }

  // MARK: - AR session

  private func startSessionIfNeeded() {
    guard ARWorldTrackingConfiguration.isSupported else {
      onError("unsupported", "ARKit world tracking is not supported on this device")
      return
    }
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      runSession()
    case .notDetermined:
      pendingStart = true
      AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
        DispatchQueue.main.async {
          guard let self = self, self.pendingStart else { return }
          self.pendingStart = false
          if granted {
            self.runSession()
          } else {
            self.onError("permissionDenied", "Camera permission is required for AR")
          }
        }
      }
    default:
      onError("permissionDenied", "Camera permission is required for AR")
    }
  }

  private func runSession() {
    guard !isSessionRunning else { return }
    let configuration = ARWorldTrackingConfiguration()
    configuration.frameSemantics = [.lightEstimation]

    if options.mode == .image {
      // Image-target mode: the model is pinned to the printed card. The anchor pose is
      // re-derived from the card image every frame it is seen, so it does not depend on
      // world tracking staying accurate.
      guard let referenceImage = loadReferenceImage() else {
        onError("targetImageMissing", "Reference image could not be loaded: \(options.targetImagePath ?? "")")
        return
      }
      configuration.planeDetection = []
      configuration.detectionImages = [referenceImage]
      configuration.maximumNumberOfTrackedImages = 1
    } else {
      configuration.planeDetection = options.planeDetection.planeDetection
    }

    sceneView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    isSessionRunning = true
  }

  /// Builds an ARKit reference image from the card artwork file at its physical printed width.
  private func loadReferenceImage() -> ARReferenceImage? {
    guard let path = options.targetImagePath else { return nil }
    let url = path.hasPrefix("file://") ? (URL(string: path) ?? URL(fileURLWithPath: path)) : URL(fileURLWithPath: path)
    guard let image = UIImage(contentsOfFile: url.path), let cgImage = image.cgImage else { return nil }
    let width = CGFloat(options.targetImageWidthMeters ?? 0.055)
    guard width > 0 else { return nil }
    let reference = ARReferenceImage(cgImage, orientation: .up, physicalWidth: width)
    reference.name = "atlas-card"
    return reference
  }

  private func pauseSession() {
    pendingStart = false
    guard isSessionRunning else { return }
    sceneView.session.pause()
    isSessionRunning = false
  }

  @objc private func appDidEnterBackground() {
    sceneView.session.pause()
    isSessionRunning = false
  }

  @objc private func appWillEnterForeground() {
    if containerView.window != nil {
      startSessionIfNeeded()
    }
  }

  // MARK: - Model loading

  private func loadModelIfNeeded() {
    let path = modelPath
    guard !path.isEmpty else {
      onError("modelLoadFailed", "Model path is empty")
      return
    }
    let url: URL
    if path.hasPrefix("file://"), let uri = URL(string: path) {
      url = uri
    } else {
      url = URL(fileURLWithPath: path)
    }
    guard FileManager.default.fileExists(atPath: url.path) else {
      onError("modelLoadFailed", "Model file not found at \(path)")
      return
    }
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      do {
        let source = GLTFSceneSource(url: url)
        let scene = try source.scene()
        DispatchQueue.main.async {
          self?.installLoadedScene(scene)
        }
      } catch {
        DispatchQueue.main.async {
          self?.onError("modelLoadFailed", error.localizedDescription)
        }
      }
    }
  }

  private func installLoadedScene(_ scene: SCNScene) {
    let content = SCNNode()
    for child in scene.rootNode.childNodes {
      content.addChildNode(child.clone())
    }

    // Bottom-align and centre the model on the anchor, so it sits on the surface.
    let (min, max) = content.boundingBox
    let centerX = (min.x + max.x) / 2
    let centerZ = (min.z + max.z) / 2
    content.pivot = SCNMatrix4MakeTranslation(centerX, min.y, centerZ)

    let wrapper = SCNNode()
    wrapper.addChildNode(content)
    applyTransform(wrapper)
    modelRootNode = wrapper

    if let placedNode = placedNode {
      placedNode.addChildNode(wrapper)
      applyTransformToModel()
    } else if let imageAnchorNode = imageAnchorNode {
      wrapper.position = SCNVector3(x: 0, y: 0.01, z: 0)
      imageAnchorNode.addChildNode(wrapper)
      applyTransformToModel()
    }
  }

  private func applyTransformToModel() {
    guard let modelRootNode = modelRootNode else { return }
    applyTransform(modelRootNode)
  }

  private func applyTransform(_ node: SCNNode) {
    node.scale = SCNVector3(x: modelScale, y: modelScale, z: modelScale)
    node.eulerAngles = SCNVector3(x: 0, y: rotationY, z: 0)
  }

  // MARK: - Placement

  @objc private func handleTap(_ recognizer: UITapGestureRecognizer) {
    if options.mode == .image { return }
    let location = recognizer.location(in: sceneView)
    let alignment: ARRaycastQuery.TargetAlignment
    switch options.planeDetection {
    case .horizontal: alignment = .horizontal
    case .vertical: alignment = .vertical
    case .both: alignment = .any
    }
    guard let query = sceneView.raycastQuery(from: location, allowing: .estimatedPlane, alignment: alignment) else {
      onPlacementMissed("noHit")
      return
    }
    let results = sceneView.session.raycast(query)
    guard let result = results.first else {
      onPlacementMissed("noHit")
      return
    }
    placeModel(at: result.worldTransform)
  }

  private func placeModel(at transform: simd_float4x4) {
    clearPlacement(notify: false)

    let anchor = ARAnchor(name: ArPlacementPlatformView.placementAnchorName, transform: transform)
    sceneView.session.add(anchor: anchor)
    placedAnchor = anchor
    onPlaced()
  }

  private func clearPlacement(notify: Bool) {
    if let anchor = placedAnchor {
      sceneView.session.remove(anchor: anchor)
      placedAnchor = nil
    }
    // Detach the model first so it can be re-attached to the next anchor.
    modelRootNode?.removeFromParentNode()
    placedNode?.removeFromParentNode()
    placedNode = nil
    imageAnchorNode?.removeFromParentNode()
    imageAnchorNode = nil
    if notify {
      onCleared()
    }
  }

  // MARK: - ARSCNViewDelegate

  func renderer(_ renderer: SCNSceneRenderer, didAdd node: SCNNode, for anchor: ARAnchor) {
    if let imageAnchor = anchor as? ARImageAnchor {
      imageAnchorNode = node
      if let modelRootNode = modelRootNode, modelRootNode.parent == nil {
        // Stand the model up on the card: slightly above the card plane, centred.
        modelRootNode.position = SCNVector3(x: 0, y: 0.01, z: 0)
        node.addChildNode(modelRootNode)
        applyTransformToModel()
      }
      if imageAnchor.isTracked {
        onPlaced()
      }
      return
    }
    if anchor.name == ArPlacementPlatformView.placementAnchorName {
      placedNode = node
      if let modelRootNode = modelRootNode, modelRootNode.parent == nil {
        node.addChildNode(modelRootNode)
        applyTransformToModel()
      }
      return
    }
    guard let planeAnchor = anchor as? ARPlaneAnchor else { return }
    guard options.showPlaneVisualizers else { return }
    addPlaneNode(for: planeAnchor, on: node)
  }

  func renderer(_ renderer: SCNSceneRenderer, didUpdate node: SCNNode, for anchor: ARAnchor) {
    if let imageAnchor = anchor as? ARImageAnchor {
      let isTracked = imageAnchor.isTracked
      if isTracked != imageAnchorWasTracked {
        imageAnchorWasTracked = isTracked
        if isTracked {
          onPlaced()
        } else {
          onCleared()
        }
      }
      return
    }
    guard let planeAnchor = anchor as? ARPlaneAnchor, options.showPlaneVisualizers else { return }
    updatePlaneNode(for: planeAnchor)
  }

  func renderer(_ renderer: SCNSceneRenderer, didRemove node: SCNNode, for anchor: ARAnchor) {
    if anchor is ARImageAnchor {
      imageAnchorWasTracked = false
      imageAnchorNode = nil
      onCleared()
      return
    }
    if anchor is ARPlaneAnchor {
      planeNodes.removeValue(forKey: anchor.identifier)
    }
  }

  /// Tracks the last reported "card is visible" state so onPlaced/onCleared fire once per change.
  private var imageAnchorWasTracked = false

  // MARK: - ARSessionDelegate

  func session(_ session: ARSession, didFailWithError error: Error) {
    onError("sessionFailed", error.localizedDescription)
  }

  func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
    let wire: String
    var reason: String?
    switch camera.trackingState {
    case .normal:
      wire = "tracking"
    case .notAvailable:
      wire = "stopped"
      reason = "NOT_AVAILABLE"
    case .limited(let limitedReason):
      wire = "paused"
      switch limitedReason {
      case .initializing: reason = "INITIALIZING"
      case .excessiveMotion: reason = "EXCESSIVE_MOTION"
      case .insufficientFeatures: reason = "INSUFFICIENT_FEATURES"
      case .relocalizing: reason = "RELOCALIZING"
      @unknown default: reason = "UNKNOWN"
      }
    @unknown default:
      wire = "unknown"
    }
    if wire != lastTrackingWire {
      lastTrackingWire = wire
      onTrackingChanged(wire, reason)
    }
  }

  // MARK: - Plane visualizers

  private func addPlaneNode(for anchor: ARPlaneAnchor, on node: SCNNode) {
    let plane = SCNPlane(
      width: CGFloat(anchor.extent.x),
      height: CGFloat(anchor.extent.z)
    )
    let material = SCNMaterial()
    material.diffuse.contents = UIColor(white: 1.0, alpha: 0.25)
    material.isDoubleSided = true
    plane.materials = [material]
    let planeNode = SCNNode(geometry: plane)
    planeNode.eulerAngles.x = -.pi / 2
    planeNode.position = SCNVector3(x: anchor.center.x, y: 0, z: anchor.center.z)
    planeNode.name = "plane-\(anchor.identifier.uuidString)"
    node.addChildNode(planeNode)
    planeNodes[anchor.identifier] = planeNode
  }

  private func updatePlaneNode(for anchor: ARPlaneAnchor) {
    guard let planeNode = planeNodes[anchor.identifier], let plane = planeNode.geometry as? SCNPlane else {
      return
    }
    plane.width = CGFloat(anchor.extent.x)
    plane.height = CGFloat(anchor.extent.z)
    planeNode.position = SCNVector3(x: anchor.center.x, y: 0, z: anchor.center.z)
  }
}
