# flutter_ar_placement

Place a local `.glb` model in augmented reality, in-app. No URL or external
viewer required — the model is loaded from a local file path (for example a
cached download), so owner-only or ephemeral assets work.

## Why

`model_viewer_plus` / Scene Viewer and Quick Look need a publicly reachable
`https://` URL. Apps that stream or cache protected GLB files locally cannot
use them (Scene Viewer cannot open `http://127.0.0.1` app-local files).
`flutter_ar_placement` renders the model inside your own app with ARCore
(Android) and ARKit (iOS).

## Usage

```dart
import 'package:flutter_ar_placement/flutter_ar_placement.dart';

final controller = FlutterArPlacementController();

final supported = await FlutterArPlacement.isSupported();
if (!supported) {
  // Show a 2D fallback (e.g. model_viewer_plus in-app viewer).
  return;
}

ArPlacementView(
  modelPath: '/path/to/cached/model.glb',
  controller: controller,
  options: const ArPlacementOptions(
    planeDetection: PlaneDetection.horizontalAndVertical,
    scale: 0.5,
  ),
  onModelPlaced: () => debugPrint('Model placed'),
  onError: (error) => debugPrint('AR error: ${error.code} ${error.message}'),
);
```

Reset the placement (scan again):

```dart
await controller.reset();
```

### API

| Symbol | Description |
| --- | --- |
| `ArPlacementView` | Full-screen widget hosting the AR session and the GLB model. |
| `FlutterArPlacementController` | Per-view controls: `reset()`, `clearModel()`, `setScale()`, `setRotation()`, `setModel()`, `modelPlaced` (`ValueListenable<bool>`). |
| `FlutterArPlacement.isSupported()` | `Future<bool>` — device supports AR placement and the platform implementation is available. |
| `ArPlacementOptions` | `planeDetection`, `showPlaneVisualizers`, `scale`, `rotationY` (radians). |
| `ArPlacementError` / `ArPlacementErrorCode` | Surfaced through `ArPlacementView.onError`. |

The `modelPath` is a local filesystem path (or `file://` URI) to a `.glb`
asset. The host app is responsible for downloading/caching it.

## Platform status

| Platform | Status |
| --- | --- |
| Android | Implemented (`0.2.0`) — ARCore via SceneView 4.81.0 (Filament, Compose), plane detection, tap-to-place, local GLB loading. |
| iOS | Implemented (`0.3.0`) — ARKit (`ARSCNView`, SceneKit) with plane detection, tap-to-place and local GLB loading via GLTFSceneKit. |

## Android integration notes

The plugin manifest already declares what ARCore needs:

- `android.permission.CAMERA`
- `uses-feature android:name="android.hardware.camera.ar" android:required="false"`
- `<meta-data android:name="com.google.ar.core" android:value="optional" />`

Camera permission is requested at runtime by the AR view the first time it is shown
(via the host `FlutterActivity`; no `ComponentActivity` is required).

`isSupported()` resolves ARCore availability asynchronously (`ArCoreApk.checkAvailabilityAsync`)
and returns `true` when the device supports ARCore (including when Google Play Services for AR
still needs to be installed — the AR view then runs ARCore's install/update flow).

## iOS integration notes

- Add `NSCameraUsageDescription` to the host app's `Info.plist` (ARKit requires camera access).
- The plugin uses ARKit world tracking (`ARWorldTrackingConfiguration`) with an `ARSCNView`, and
  loads the local `.glb` with [GLTFSceneKit](https://github.com/magicien/GLTFSceneKit)
  (CocoaPods dependency `GLTFSceneKit ~> 0.3.0`; Swift Package dependency `>= 0.4.0`).
- `isSupported()` returns `ARWorldTrackingConfiguration.isSupported`.
- Camera permission is requested on first display; denial emits `permissionDenied`.
- Behaviour matches Android: tap a plane/system to place (raycast), bottom-aligned model,
  `reset` / `clearModel` / `setScale` / `setRotation` / `setModel` and the same events.

### Behaviour on Android

- Tap a detected plane (or an instant-placement point) to place the model; bottom-aligned on
  the anchor. Tapping again moves the model to the new hit.
- `reset()` / `clearModel()` detach the anchor and emit `onModelCleared`.
- `setScale()` / `setRotation()` update the placed model live; `setModel()` loads a new file.
- `onError` codes: `unsupported`, `permissionDenied`, `modelLoadFailed`, `sessionFailed`.

## Example

```bash
cd example
flutter run
```

## License

MIT — see [LICENSE](LICENSE).
