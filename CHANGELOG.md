## 0.2.6

* **Image-target placement (`ArPlacementMode.image`)** — pin the model to a printed
  reference image (an Atlas card face) instead of a world anchor. New
  `ArPlacementOptions.mode`, `targetImagePath` (local file) and
  `targetImageWidthMeters` (physical printed width). Android uses ARCore
  `AugmentedImageDatabase` (built at runtime from the local PNG, via SceneView's
  `RuntimeAugmentedImageDatabase` + `AugmentedImageNode`); iOS uses ARKit
  `ARReferenceImage` / `ARImageAnchor`. No tap, no plane detection in this mode:
  the model appears when the image is seen (`onModelPlaced`) and disappears when it
  is lost (`onModelCleared`). The image pose is re-derived every frame it is seen,
  so the model stays pinned even on a device whose visual-inertial tracking drifts.
* New error codes: `targetImageMissing`, `targetImageLowQuality`, `targetImageInvalid`.

## 0.2.5

* Fix the placed model drifting / sliding around even while the phone is held still.
  A tap that resolved through Instant Placement (`hitTestInstantPlacement`) produced an
  anchor tied to a screen-space `InstantPlacementPoint`, whose pose ARCore re-estimates
  every frame from the current camera ray — so the anchor (and the model) kept moving.
  The hit pose is now snapshotted into a plain world-fixed `Session.createAnchor(hitPose)`
  anchor, and re-anchored once at the true depth when the point reports `FULL_TRACKING`.
  Plane hits are unchanged (they already anchored directly).
* Detach the placement anchor when the AR view is disposed (it was only detached on
  reset/re-tap, leaving the anchor registered with the session until it closed).

## 0.2.4

* Report camera tracking state to Dart: new `ArTrackingInfo` / `ArTrackingState`
  (`onTrackingChanged` on `ArPlacementView`, `controller.tracking`) and a native
  `onTrackingStateChanged` event. Emitted on change only, so a UI can explain that
  placement is not possible yet (ARCore initialising, or the device's
  visual-inertial tracker cannot hold a lock) instead of showing a "tap to place"
  hint that does nothing.
* Report missed taps: new `ArPlacementMissReason` / `onPlacementMissed`. The native
  side used to drop a tap silently whenever the hit test returned nothing (most
  often because the camera was not in `TrackingState.TRACKING`); it now emits
  `noFrame` / `notTracking` / `noHit` and logs one diagnostic line per tap
  (x, y, tracking state, hit state, anchored) under tag `ArPlacementScreen`.
* iOS: also report `cameraDidChangeTrackingState` and missed-raycast taps.

## 0.2.3

* Fix Android camera preview only covering a strip at the top of the view: `ARSceneView`
  now uses `SurfaceType.TextureSurface` (TextureView) instead of the default
  `SurfaceType.Surface`. The plugin's Compose scene lives inside a Flutter platform view,
  which Flutter hosts in a texture layer (`createForTextureLayer`); a `SurfaceView`
  punches a hole into the window and does not composite into that layer, so only part of
  the camera was visible. A `TextureView` renders inline into the platform view's buffer.

## 0.2.2

* Fix Android crash on the next step of platform-view creation: the host `ComposeView`
  let Compose resolve the window recomposer, which walks up to Flutter's root
  `FlutterView` (no `ViewTreeLifecycleOwner`) and threw `ViewTreeLifecycleOwner not
  found from io.flutter.embedding.android.FlutterView`. The plugin now creates its own
  lifecycle-aware recomposer and sets it as the parent composition context.

## 0.2.1

* Fix Android crash on platform-view creation: `ArPlacementComposeHostView` moved its
  `LifecycleRegistry` to `RESUMED` before `SavedStateRegistryController.performAttach()`,
  which throws `IllegalStateException: Restarter must be created only during owner's
  initialization stage` on androidx.savedstate (the "Restarter…" error when
  `ArPlacementView` is mounted). The registry now stays `INITIALIZED` through
  attach + restore and is moved to `RESUMED` afterwards, then `DESTROYED` on dispose.

## 0.2.0

* Android implementation: ARCore plane detection and tap-to-place via SceneView 4.81.0
  (Filament, Compose-hosted platform view). Loads a local `.glb` from a filesystem path
  or `file://` URI, supports instant placement, `reset` / `clearModel` / `setScale` /
  `setRotation` / `setModel`, and reports `onModelPlaced`, `onModelCleared`, `onError`.
* iOS implementation: ARKit world tracking + SceneKit (`ARSCNView`) platform view.
  Plane detection (horizontal / vertical / both), optional plane visualizers, tap-to-place
  via `raycastQuery`, bottom-aligned local `.glb` loading through GLTFSceneKit,
  `reset` / `clearModel` / `setScale` / `setRotation` / `setModel`, and the same
  `onModelPlaced` / `onModelCleared` / `onError` events as Android.
* `FlutterArPlacement.isSupported()` now checks `ArCoreApk` availability on Android and
  `ARWorldTrackingConfiguration.isSupported` on iOS.
* Camera permission handling on both platforms (iOS hosts need `NSCameraUsageDescription`);
  ARCore install/update flow through the host `FlutterActivity` (no `ComponentActivity`
  requirement).

## 0.1.0

* Initial scaffold: Dart API (`ArPlacementView`, `FlutterArPlacementController`,
  `FlutterArPlacement.isSupported`), example app, channel plumbing on Android
  and iOS. Native AR rendering lands in 0.2.0.
