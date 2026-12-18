/// Which real-world surfaces the AR session looks for.
enum PlaneDetection {
  horizontal,
  vertical,
  horizontalAndVertical,
}

extension PlaneDetectionWire on PlaneDetection {
  String get wireName {
    switch (this) {
      case PlaneDetection.horizontal:
        return 'horizontal';
      case PlaneDetection.vertical:
        return 'vertical';
      case PlaneDetection.horizontalAndVertical:
        return 'both';
    }
  }
}

/// Options for [ArPlacementView].
class ArPlacementOptions {
  const ArPlacementOptions({
    this.planeDetection = PlaneDetection.horizontalAndVertical,
    this.showPlaneVisualizers = true,
    this.scale = 1.0,
    this.rotationY = 0.0,
  });

  /// Surfaces to detect for placement.
  final PlaneDetection planeDetection;

  /// Draw a subtle visualizer over detected planes.
  final bool showPlaneVisualizers;

  /// Uniform model scale applied when the model is placed.
  final double scale;

  /// Y-axis rotation (radians) applied when the model is placed.
  final double rotationY;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'planeDetection': planeDetection.wireName,
      'showPlaneVisualizers': showPlaneVisualizers,
      'scale': scale,
      'rotationY': rotationY,
    };
  }
}
