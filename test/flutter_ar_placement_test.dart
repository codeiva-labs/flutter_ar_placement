import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ar_placement/flutter_ar_placement.dart';
import 'package:flutter_ar_placement/src/method_channel_flutter_ar_placement.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void mockChannel(Future<Object?> Function(MethodCall call)? handler) {
    messenger.setMockMethodCallHandler(
      MethodChannelFlutterArPlacement.channel,
      handler == null
          ? null
          : (call) {
              calls.add(call);
              return handler(call);
            },
    );
  }

  setUp(calls.clear);
  tearDown(() => mockChannel(null));

  group('FlutterArPlacement.isSupported', () {
    test('returns the native answer', () async {
      mockChannel((_) async => true);
      expect(await FlutterArPlacement.isSupported(), isTrue);

      mockChannel((_) async => false);
      expect(await FlutterArPlacement.isSupported(), isFalse);
    });

    test('treats a null native reply as unsupported', () async {
      mockChannel((_) async => null);
      expect(await FlutterArPlacement.isSupported(), isFalse);
    });
  });

  group('FlutterArPlacementController', () {
    late FlutterArPlacementController controller;

    setUp(() {
      mockChannel((_) async => null);
      controller = FlutterArPlacementController();
    });

    test('reset sends controllerId', () async {
      await controller.reset();
      expect(calls.single.method, 'reset');
      expect(calls.single.arguments, <String, Object?>{
        'controllerId': controller.controllerId,
      });
    });

    test('clearModel sends controllerId', () async {
      await controller.clearModel();
      expect(calls.single.method, 'clearModel');
      expect(calls.single.arguments, <String, Object?>{
        'controllerId': controller.controllerId,
      });
    });

    test('setScale sends scale', () async {
      await controller.setScale(0.5);
      expect(calls.single.method, 'setScale');
      expect(calls.single.arguments, <String, Object?>{
        'controllerId': controller.controllerId,
        'scale': 0.5,
      });
    });

    test('setRotation sends rotationY in radians', () async {
      await controller.setRotation(1.57);
      expect(calls.single.method, 'setRotation');
      expect(calls.single.arguments, <String, Object?>{
        'controllerId': controller.controllerId,
        'rotationY': 1.57,
      });
    });

    test('setModel sends modelPath', () async {
      await controller.setModel('/tmp/model.glb');
      expect(calls.single.method, 'setModel');
      expect(calls.single.arguments, <String, Object?>{
        'controllerId': controller.controllerId,
        'modelPath': '/tmp/model.glb',
      });
    });

    test('starts unplaced and updates modelPlaced', () {
      expect(controller.modelPlaced.value, isFalse);
      controller.setModelPlaced(true);
      expect(controller.modelPlaced.value, isTrue);
    });
  });

  group('ArPlacementOptions', () {
    test('serialises defaults', () {
      expect(const ArPlacementOptions().toMap(), <String, Object?>{
        'planeDetection': 'both',
        'showPlaneVisualizers': true,
        'scale': 1.0,
        'rotationY': 0.0,
        'mode': 'plane',
      });
    });

    test('serialises custom values', () {
      expect(
        const ArPlacementOptions(
          planeDetection: PlaneDetection.vertical,
          showPlaneVisualizers: false,
          scale: 2.0,
          rotationY: 0.5,
        ).toMap(),
        <String, Object?>{
          'planeDetection': 'vertical',
          'showPlaneVisualizers': false,
          'scale': 2.0,
          'rotationY': 0.5,
          'mode': 'plane',
        },
      );
    });

    test('serialises image-target mode', () {
      expect(
        const ArPlacementOptions(
          mode: ArPlacementMode.image,
          targetImagePath: '/tmp/card.png',
          targetImageWidthMeters: 0.055,
        ).toMap(),
        <String, Object?>{
          'planeDetection': 'both',
          'showPlaneVisualizers': true,
          'scale': 1.0,
          'rotationY': 0.0,
          'mode': 'image',
          'targetImagePath': '/tmp/card.png',
          'targetImageWidthM': 0.055,
        },
      );
    });
  });

  group('ArPlacementError', () {
    test('parses wire values', () {
      final error = ArPlacementError.fromMap(<Object?, Object?>{
        'code': 'modelLoadFailed',
        'message': 'bad glb',
      });
      expect(error.code, ArPlacementErrorCode.modelLoadFailed);
      expect(error.message, 'bad glb');
    });

    test('maps unknown codes to unknown', () {
      expect(
        ArPlacementError.fromMap(<Object?, Object?>{'code': 'nope'}).code,
        ArPlacementErrorCode.unknown,
      );
    });
  });

  group('ArPlacementView', () {
    testWidgets('shows placeholder when unsupported', (tester) async {
      mockChannel((call) async => call.method == 'isSupported' ? false : null);
      await tester.pumpWidget(
        const MaterialApp(
          home: ArPlacementView(modelPath: '/tmp/model.glb'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('AR placement is not supported on this device.'),
        findsOneWidget,
      );
    });

    testWidgets('uses unsupportedBuilder when provided', (tester) async {
      mockChannel((call) async => call.method == 'isSupported' ? false : null);
      await tester.pumpWidget(
        MaterialApp(
          home: ArPlacementView(
            modelPath: '/tmp/model.glb',
            unsupportedBuilder: (_) => const Text('fallback viewer'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('fallback viewer'), findsOneWidget);
    });

    testWidgets('routes native onModelPlaced to controller and callback', (
      tester,
    ) async {
      mockChannel((call) async => call.method == 'isSupported' ? false : null);
      final controller = FlutterArPlacementController();
      var placedCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: ArPlacementView(
            modelPath: '/tmp/model.glb',
            controller: controller,
            onModelPlaced: () => placedCalls++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await messenger.handlePlatformMessage(
        MethodChannelFlutterArPlacement.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('onModelPlaced', <String, Object?>{
            'controllerId': controller.controllerId,
          }),
        ),
        (_) {},
      );
      await tester.pump();

      expect(controller.modelPlaced.value, isTrue);
      expect(placedCalls, 1);
    });

    testWidgets('routes native onError to onError callback', (tester) async {
      mockChannel((call) async => call.method == 'isSupported' ? false : null);
      final controller = FlutterArPlacementController();
      ArPlacementError? received;

      await tester.pumpWidget(
        MaterialApp(
          home: ArPlacementView(
            modelPath: '/tmp/model.glb',
            controller: controller,
            onError: (error) => received = error,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await messenger.handlePlatformMessage(
        MethodChannelFlutterArPlacement.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('onError', <String, Object?>{
            'controllerId': controller.controllerId,
            'code': 'modelLoadFailed',
            'message': 'bad glb',
          }),
        ),
        (_) {},
      );
      await tester.pump();

      expect(received?.code, ArPlacementErrorCode.modelLoadFailed);
      expect(received?.message, 'bad glb');
    });

    testWidgets('routes native tracking state to controller and callback', (
      tester,
    ) async {
      mockChannel((call) async => call.method == 'isSupported' ? false : null);
      final controller = FlutterArPlacementController();
      ArTrackingInfo? received;

      await tester.pumpWidget(
        MaterialApp(
          home: ArPlacementView(
            modelPath: '/tmp/model.glb',
            controller: controller,
            onTrackingChanged: (info) => received = info,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await messenger.handlePlatformMessage(
        MethodChannelFlutterArPlacement.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('onTrackingStateChanged', <String, Object?>{
            'controllerId': controller.controllerId,
            'state': 'paused',
            'reason': 'NONE',
          }),
        ),
        (_) {},
      );
      await tester.pump();

      expect(received?.state, ArTrackingState.paused);
      expect(controller.tracking.value.state, ArTrackingState.paused);
    });

    testWidgets('routes native placement miss to callback', (tester) async {
      mockChannel((call) async => call.method == 'isSupported' ? false : null);
      final controller = FlutterArPlacementController();
      ArPlacementMissReason? missed;

      await tester.pumpWidget(
        MaterialApp(
          home: ArPlacementView(
            modelPath: '/tmp/model.glb',
            controller: controller,
            onPlacementMissed: (reason) => missed = reason,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await messenger.handlePlatformMessage(
        MethodChannelFlutterArPlacement.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('onPlacementMissed', <String, Object?>{
            'controllerId': controller.controllerId,
            'reason': 'notTracking',
          }),
        ),
        (_) {},
      );
      await tester.pump();

      expect(missed, ArPlacementMissReason.notTracking);
    });

    testWidgets('does not dispose a caller-supplied controller', (
      tester,
    ) async {
      mockChannel((call) async => call.method == 'isSupported' ? false : null);
      final controller = FlutterArPlacementController();

      await tester.pumpWidget(
        MaterialApp(
          home: ArPlacementView(
            modelPath: '/tmp/model.glb',
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      // Still usable after the view is gone.
      controller.setModelPlaced(true);
      expect(controller.modelPlaced.value, isTrue);
      expect(debugDefaultTargetPlatformOverride, isNull);
    });
  });

  group('ArTrackingInfo', () {
    test('parses wire values', () {
      final info = ArTrackingInfo.fromMap(<Object?, Object?>{
        'state': 'paused',
        'reason': 'NONE',
      });
      expect(info.state, ArTrackingState.paused);
      expect(info.failureReason, 'NONE');
      expect(info.isTracking, isFalse);

      final tracking = ArTrackingInfo.fromMap(<Object?, Object?>{
        'state': 'tracking',
      });
      expect(tracking.state, ArTrackingState.tracking);
      expect(tracking.failureReason, isNull);
      expect(tracking.isTracking, isTrue);
    });

    test('maps unknown values to unknown', () {
      expect(ArTrackingState.fromWire('bogus'), ArTrackingState.unknown);
      expect(ArTrackingState.fromWire(null), ArTrackingState.unknown);
    });
  });

  group('ArPlacementMissReason', () {
    test('parses wire values', () {
      expect(ArPlacementMissReason.fromWire('notTracking'), ArPlacementMissReason.notTracking);
      expect(ArPlacementMissReason.fromWire('noHit'), ArPlacementMissReason.noHit);
      expect(ArPlacementMissReason.fromWire('noFrame'), ArPlacementMissReason.noFrame);
      expect(ArPlacementMissReason.fromWire(null), ArPlacementMissReason.unknown);
    });
  });
}

