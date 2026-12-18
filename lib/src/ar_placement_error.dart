/// Error categories reported by the native AR implementation.
enum ArPlacementErrorCode {
  unsupported,
  permissionDenied,
  modelLoadFailed,
  sessionFailed,
  placementFailed,
  unknown;

  static ArPlacementErrorCode fromWire(String? value) {
    switch (value) {
      case 'unsupported':
        return ArPlacementErrorCode.unsupported;
      case 'permissionDenied':
        return ArPlacementErrorCode.permissionDenied;
      case 'modelLoadFailed':
        return ArPlacementErrorCode.modelLoadFailed;
      case 'sessionFailed':
        return ArPlacementErrorCode.sessionFailed;
      case 'placementFailed':
        return ArPlacementErrorCode.placementFailed;
      default:
        return ArPlacementErrorCode.unknown;
    }
  }
}

/// An error raised by the AR placement session.
class ArPlacementError {
  const ArPlacementError({required this.code, this.message});

  final ArPlacementErrorCode code;
  final String? message;

  factory ArPlacementError.fromMap(Map<Object?, Object?> map) {
    return ArPlacementError(
      code: ArPlacementErrorCode.fromWire(map['code'] as String?),
      message: map['message'] as String?,
    );
  }

  @override
  String toString() => 'ArPlacementError(${code.name}: $message)';
}
