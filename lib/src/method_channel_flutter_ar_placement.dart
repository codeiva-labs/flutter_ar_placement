import 'package:flutter/services.dart';

import 'platform_interface.dart';

/// Default [FlutterArPlacementPlatform] backed by a single method channel.
///
/// Dart -> native calls are sent over [channel]; native -> Dart events
/// (`onModelPlaced`, `onError`, ...) arrive as method calls on the same
/// channel with a `controllerId` argument and are routed to the matching view.
class MethodChannelFlutterArPlacement extends FlutterArPlacementPlatform {
  static const MethodChannel channel =
      MethodChannel('dev.codeiva/flutter_ar_placement');

  final Map<int, ArPlacementEventCallback> _callbacks =
      <int, ArPlacementEventCallback>{};

  @override
  Future<bool> isSupported() async {
    final result = await channel.invokeMethod<bool>('isSupported');
    return result ?? false;
  }

  @override
  Future<void> reset(int controllerId) {
    return channel.invokeMethod<void>('reset', <String, Object?>{
      'controllerId': controllerId,
    });
  }

  @override
  Future<void> clearModel(int controllerId) {
    return channel.invokeMethod<void>('clearModel', <String, Object?>{
      'controllerId': controllerId,
    });
  }

  @override
  Future<void> setScale(int controllerId, double scale) {
    return channel.invokeMethod<void>('setScale', <String, Object?>{
      'controllerId': controllerId,
      'scale': scale,
    });
  }

  @override
  Future<void> setRotation(int controllerId, double rotationY) {
    return channel.invokeMethod<void>('setRotation', <String, Object?>{
      'controllerId': controllerId,
      'rotationY': rotationY,
    });
  }

  @override
  Future<void> setModel(int controllerId, String modelPath) {
    return channel.invokeMethod<void>('setModel', <String, Object?>{
      'controllerId': controllerId,
      'modelPath': modelPath,
    });
  }

  @override
  void setEventCallback(
    int controllerId,
    ArPlacementEventCallback? callback,
  ) {
    if (callback == null) {
      _callbacks.remove(controllerId);
      if (_callbacks.isEmpty) {
        channel.setMethodCallHandler(null);
      }
      return;
    }
    _callbacks[controllerId] = callback;
    channel.setMethodCallHandler(_handleNativeCall);
  }

  Future<Object?> _handleNativeCall(MethodCall call) async {
    final arguments = call.arguments;
    final map = arguments is Map
        ? arguments.cast<Object?, Object?>()
        : const <Object?, Object?>{};
    final controllerId = map['controllerId'];
    if (controllerId is int) {
      _callbacks[controllerId]?.call(call.method, map);
    }
    return null;
  }
}
