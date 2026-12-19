/// Camera tracking state reported by the native AR session.
enum ArTrackingState {
  tracking,
  paused,
  stopped,
  unknown;

  static ArTrackingState fromWire(String? value) {
    switch (value) {
      case 'tracking':
        return ArTrackingState.tracking;
      case 'paused':
        return ArTrackingState.paused;
      case 'stopped':
        return ArTrackingState.stopped;
      default:
        return ArTrackingState.unknown;
    }
  }
}

/// Snapshot of the AR camera's tracking state.
///
/// Placement requires [ArTrackingState.tracking]: while the session is
/// `paused` (ARCore still initialising, or the device's visual-inertial
/// tracker cannot hold a lock) every tap is dropped by the native hit test.
/// Surface this to the user instead of leaving a "tap to place" hint up.
class ArTrackingInfo {
  const ArTrackingInfo({
    this.state = ArTrackingState.unknown,
    this.failureReason,
  });

  final ArTrackingState state;

  /// Native failure reason (e.g. `INSUFFICIENT_FEATURES`, `EXCESSIVE_MOTION`,
  /// `INSUFFICIENT_LIGHT`, `BAD_STATE`, `CAMERA_UNAVAILABLE`), `null` while
  /// tracking or when the platform reports none.
  final String? failureReason;

  bool get isTracking => state == ArTrackingState.tracking;

  factory ArTrackingInfo.fromMap(Map<Object?, Object?> map) {
    return ArTrackingInfo(
      state: ArTrackingState.fromWire(map['state'] as String?),
      failureReason: map['reason'] as String?,
    );
  }

  @override
  String toString() => 'ArTrackingInfo(${state.name}: $failureReason)';
}

/// Why a tap did not place a model.
enum ArPlacementMissReason {
  /// No AR frame has arrived yet.
  noFrame,

  /// The camera is not tracking, so the native hit test is not allowed.
  notTracking,

  /// Tracking was fine but nothing surfaced under the finger.
  noHit,

  unknown;

  static ArPlacementMissReason fromWire(String? value) {
    switch (value) {
      case 'noFrame':
        return ArPlacementMissReason.noFrame;
      case 'notTracking':
        return ArPlacementMissReason.notTracking;
      case 'noHit':
        return ArPlacementMissReason.noHit;
      default:
        return ArPlacementMissReason.unknown;
    }
  }
}
