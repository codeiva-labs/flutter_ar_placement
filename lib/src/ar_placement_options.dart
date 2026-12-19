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

/// How the model is anchored in the world.
enum ArPlacementMode {
  /// Tap a detected surface to place the model (plane detection + tap).
  plane,

  /// Pin the model to a registered reference image (a printed card): no tap,
  /// no world anchor. The model appears when the image is seen and disappears
  /// when it is lost.
  image,
}

extension ArPlacementModeWire on ArPlacementMode {
  String get wireName => this == ArPlacementMode.image ? 'image' : 'plane';
}

/// Options for [ArPlacementView].
class ArPlacementOptions {
  const ArPlacementOptions({
    this.planeDetection = PlaneDetection.horizontalAndVertical,
    this.showPlaneVisualizers = true,
    this.scale = 1.0,
    this.rotationY = 0.0,
    this.mode = ArPlacementMode.plane,
    this.targetImagePath,
    this.targetImageWidthMeters,
  });

  /// Surfaces to detect for placement.
  final PlaneDetection planeDetection;

  /// Draw a subtle visualizer over detected planes.
  final bool showPlaneVisualizers;

  /// Uniform model scale applied when the model is placed.
  final double scale;

  /// Y-axis rotation (radians) applied when the model is placed.
  final double rotationY;

  /// Plane tap placement (default) or image-target tracking.
  final ArPlacementMode mode;

  /// Local file path (or `file://` URI) of the reference image to track in
  /// [ArPlacementMode.image]. Use the same artwork the card is printed with.
  final String? targetImagePath;

  /// Physical width of the printed reference image, in metres. Gives ARCore
  /// the real-world scale of the target and makes the first detection direct.
  final double? targetImageWidthMeters;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'planeDetection': planeDetection.wireName,
      'showPlaneVisualizers': showPlaneVisualizers,
      'scale': scale,
      'rotationY': rotationY,
      'mode': mode.wireName,
      if (targetImagePath != null) 'targetImagePath': targetImagePath,
      if (targetImageWidthMeters != null)
        'targetImageWidthM': targetImageWidthMeters,
    };
  }
}
