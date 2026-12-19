import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'method_channel_flutter_ar_placement.dart';

/// Signature for native events routed back to a single view/controller.
typedef ArPlacementEventCallback = void Function(
  String method,
  Map<Object?, Object?> arguments,
);

/// Platform interface for the flutter_ar_placement plugin.
abstract class FlutterArPlacementPlatform extends PlatformInterface {
  FlutterArPlacementPlatform() : super(token: _token);

  static final Object _token = Object();

  static FlutterArPlacementPlatform _instance =
      MethodChannelFlutterArPlacement();

  static FlutterArPlacementPlatform get instance => _instance;

  static set instance(FlutterArPlacementPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<bool> isSupported() {
    throw UnimplementedError('isSupported() has not been implemented.');
  }

  Future<void> reset(int controllerId) {
    throw UnimplementedError('reset() has not been implemented.');
  }

  Future<void> clearModel(int controllerId) {
    throw UnimplementedError('clearModel() has not been implemented.');
  }

  Future<void> setScale(int controllerId, double scale) {
    throw UnimplementedError('setScale() has not been implemented.');
  }

  Future<void> setRotation(int controllerId, double rotationY) {
    throw UnimplementedError('setRotation() has not been implemented.');
  }

  Future<void> setModel(int controllerId, String modelPath) {
    throw UnimplementedError('setModel() has not been implemented.');
  }

  /// Registers (or clears, with `null`) the event callback for [controllerId].
  void setEventCallback(
    int controllerId,
    ArPlacementEventCallback? callback,
  ) {
    throw UnimplementedError('setEventCallback() has not been implemented.');
  }
}
