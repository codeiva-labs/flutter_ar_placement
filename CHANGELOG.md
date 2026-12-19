## 0.3.0

* iOS implementation: ARKit world tracking + SceneKit (`ARSCNView`) platform view.
  Plane detection (horizontal / vertical / both), optional plane visualizers, tap-to-place
  via `raycastQuery`, bottom-aligned local `.glb` loading through GLTFSceneKit,
  `reset` / `clearModel` / `setScale` / `setRotation` / `setModel`, and the same
  `onModelPlaced` / `onModelCleared` / `onError` events as Android.
* `FlutterArPlacement.isSupported()` checks `ARWorldTrackingConfiguration.isSupported`.
* Camera permission requested on first display (host app needs `NSCameraUsageDescription`).

## 0.2.0

* Android implementation: ARCore plane detection and tap-to-place via SceneView 4.81.0
  (Filament, Compose-hosted platform view). Loads a local `.glb` from a filesystem path
  or `file://` URI, supports instant placement, `reset` / `clearModel` / `setScale` /
  `setRotation` / `setModel`, and reports `onModelPlaced`, `onModelCleared`, `onError`.
* `FlutterArPlacement.isSupported()` now checks `ArCoreApk` availability on Android.
* Runtime camera permission handling and ARCore install/update flow through the host
  `FlutterActivity` (no `ComponentActivity` requirement).

## 0.1.0

* Initial scaffold: Dart API (`ArPlacementView`, `FlutterArPlacementController`,
  `FlutterArPlacement.isSupported`), example app, channel plumbing on Android
  and iOS. Native AR rendering lands in 0.2.0 (Android) and 0.3.0 (iOS).
