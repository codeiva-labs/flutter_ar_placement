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
| Android | Scaffold — channel plumbing only; ARCore/SceneView rendering in stage 2 (`0.2.0`). `isSupported()` returns `false` until then. |
| iOS | Scaffold — channel plumbing only; ARKit/RealityKit rendering in stage 3 (`0.3.0`). |

## Android integration notes (stage 2+)

- `uses-feature android:name="android.hardware.camera.ar" android:required="false"`
- `<meta-data android:name="com.google.ar.core" android:value="required" />` (or `optional` with graceful fallback)
- Camera permission is requested by ARCore / SceneView.

## Example

```bash
cd example
flutter run
```

## License

MIT — see [LICENSE](LICENSE).
