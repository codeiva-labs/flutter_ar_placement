import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'ar_placement_error.dart';
import 'ar_placement_options.dart';
import 'ar_tracking_state.dart';
import 'controller.dart';
import 'platform_interface.dart';

/// View type registered by the Android/iOS implementations.
const String kArPlacementViewType = 'dev.codeiva/flutter_ar_placement_view';

/// A widget that hosts an AR session and places a local `.glb` model on a
/// detected plane ([ArPlacementMode.plane]) or on a tracked reference image
/// ([ArPlacementMode.image]).
///
/// The view waits for [FlutterArPlacement.isSupported]; if the device or
/// platform is not supported it shows [unsupportedBuilder] (or a short
/// message).
class ArPlacementView extends StatefulWidget {
  const ArPlacementView({
    super.key,
    required this.modelPath,
    this.controller,
    this.options = const ArPlacementOptions(),
    this.onModelPlaced,
    this.onError,
    this.onTrackingChanged,
    this.onPlacementMissed,
    this.unsupportedBuilder,
  });

  /// Local filesystem path (or `file://` URI) of the `.glb` model to place.
  final String modelPath;

  /// Optional controller; the view creates and disposes one when omitted.
  final FlutterArPlacementController? controller;

  /// Session and placement options.
  final ArPlacementOptions options;

  /// Called after the model is placed on a plane (and after each reset +
  /// re-placement).
  final VoidCallback? onModelPlaced;

  /// Called when the native session reports an error.
  final ValueChanged<ArPlacementError>? onError;

  /// Called when the camera tracking state changes (on change only, not per
  /// frame). Placement only works while [ArTrackingInfo.isTracking].
  final ValueChanged<ArTrackingInfo>? onTrackingChanged;

  /// Called when a tap on the AR view did not place a model, with the reason.
  /// Lets the UI explain why nothing appeared instead of sitting on a stale
  /// "tap to place" hint.
  final ValueChanged<ArPlacementMissReason>? onPlacementMissed;

  /// Replaces the default "AR not supported" placeholder.
  final WidgetBuilder? unsupportedBuilder;

  @override
  State<ArPlacementView> createState() => _ArPlacementViewState();
}

class _ArPlacementViewState extends State<ArPlacementView> {
  late final FlutterArPlacementController _controller;
  late final bool _ownsController;
  bool? _supported;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? FlutterArPlacementController();
    FlutterArPlacementPlatform.instance
        .setEventCallback(_controller.controllerId, _handleNativeEvent);
    _checkSupport();
  }

  Future<void> _checkSupport() async {
    bool supported;
    try {
      supported = await FlutterArPlacementPlatform.instance.isSupported();
    } catch (error) {
      supported = false;
      widget.onError?.call(
        ArPlacementError(
          code: ArPlacementErrorCode.unknown,
          message: '$error',
        ),
      );
    }
    if (!mounted) return;
    setState(() => _supported = supported);
  }

  void _handleNativeEvent(String method, Map<Object?, Object?> arguments) {
    if (!mounted) return;
    switch (method) {
      case 'onModelPlaced':
        _controller.setModelPlaced(true);
        widget.onModelPlaced?.call();
      case 'onModelCleared':
        _controller.setModelPlaced(false);
      case 'onError':
        widget.onError?.call(ArPlacementError.fromMap(arguments));
      case 'onTrackingStateChanged':
        final info = ArTrackingInfo.fromMap(arguments);
        _controller.setTrackingInfo(info);
        widget.onTrackingChanged?.call(info);
      case 'onPlacementMissed':
        widget.onPlacementMissed?.call(
          ArPlacementMissReason.fromWire(arguments['reason'] as String?),
        );
      default:
        // Unknown events are ignored for forward compatibility.
        break;
    }
  }

  @override
  void dispose() {
    FlutterArPlacementPlatform.instance
        .setEventCallback(_controller.controllerId, null);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supported = _supported;
    if (supported == null) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final canHostPlatformView = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (!supported || !canHostPlatformView) {
      return widget.unsupportedBuilder?.call(context) ??
          const _ArUnsupportedPlaceholder();
    }

    final creationParams = <String, Object?>{
      'controllerId': _controller.controllerId,
      'modelPath': widget.modelPath,
      'options': widget.options.toMap(),
    };

    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidView(
        viewType: kArPlacementViewType,
        creationParams: creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        layoutDirection: TextDirection.ltr,
      );
    }

    return UiKitView(
      viewType: kArPlacementViewType,
      creationParams: creationParams,
      creationParamsCodec: const StandardMessageCodec(),
      layoutDirection: TextDirection.ltr,
    );
  }
}

class _ArUnsupportedPlaceholder extends StatelessWidget {
  const _ArUnsupportedPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'AR placement is not supported on this device.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ),
      ),
    );
  }
}
