import 'package:flutter/foundation.dart';

import 'ar_tracking_state.dart';
import 'platform_interface.dart';

int _nextControllerId = 1;

/// Controls a single [ArPlacementView].
///
/// Pass one controller per view; if you do not pass one, the view creates and
/// disposes its own.
class FlutterArPlacementController {
  FlutterArPlacementController();

  /// Stable id used to route native calls to this controller's view.
  ///
  /// Internal to the plugin; not part of the public API.
  final int controllerId = _nextControllerId++;

  final ValueNotifier<bool> _modelPlaced = ValueNotifier<bool>(false);

  final ValueNotifier<ArTrackingInfo> _tracking =
      ValueNotifier<ArTrackingInfo>(const ArTrackingInfo());

  /// Whether the current model has been placed on a plane.
  ValueListenable<bool> get modelPlaced => _modelPlaced;

  /// Latest camera tracking state (updated on change only).
  ValueListenable<ArTrackingInfo> get tracking => _tracking;

  /// Clears the placement and resumes plane scanning.
  Future<void> reset() => FlutterArPlacementPlatform.instance.reset(controllerId);

  /// Removes the placed model without restarting the session.
  Future<void> clearModel() =>
      FlutterArPlacementPlatform.instance.clearModel(controllerId);

  /// Updates the uniform scale of the placed model.
  Future<void> setScale(double scale) =>
      FlutterArPlacementPlatform.instance.setScale(controllerId, scale);

  /// Updates the Y-axis rotation (radians) of the placed model.
  Future<void> setRotation(double rotationY) =>
      FlutterArPlacementPlatform.instance.setRotation(controllerId, rotationY);

  /// Swaps the model rendered by the view. [modelPath] is a local file path.
  Future<void> setModel(String modelPath) =>
      FlutterArPlacementPlatform.instance.setModel(controllerId, modelPath);

  /// Internal to the plugin; called by [ArPlacementView].
  void setModelPlaced(bool placed) {
    _modelPlaced.value = placed;
  }

  /// Internal to the plugin; called by [ArPlacementView].
  void setTrackingInfo(ArTrackingInfo info) {
    _tracking.value = info;
  }

  /// Releases resources held by the controller.
  void dispose() {
    _modelPlaced.dispose();
    _tracking.dispose();
  }
}
