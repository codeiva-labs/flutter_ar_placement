import 'platform_interface.dart';

/// Entry point for plugin-wide queries.
class FlutterArPlacement {
  FlutterArPlacement._();

  /// Whether this device and platform implementation can run an AR placement
  /// session.
  ///
  /// Returns `false` on unsupported platforms, devices without ARCore/ARKit,
  /// and while the native implementation is still a scaffold stub.
  static Future<bool> isSupported() {
    return FlutterArPlacementPlatform.instance.isSupported();
  }
}
