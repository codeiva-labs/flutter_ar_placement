import 'package:material_ui/material_ui.dart';
import 'package:flutter_ar_placement/flutter_ar_placement.dart';

void main() {
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'flutter_ar_placement example',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _controller = FlutterArPlacementController();
  final _modelPath = TextEditingController(text: '/sdcard/Download/model.glb');
  bool? _supported;
  String _status = 'Checking AR support…';

  @override
  void initState() {
    super.initState();
    _refreshSupport();
  }

  Future<void> _refreshSupport() async {
    final supported = await FlutterArPlacement.isSupported();
    if (!mounted) return;
    setState(() {
      _supported = supported;
      _status = supported ? 'Ready' : 'AR not supported on this device';
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _modelPath.dispose();
    super.dispose();
  }

  Future<void> _openAr() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ArScreen(
          controller: _controller,
          modelPath: _modelPath.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final supported = _supported;
    return Scaffold(
      appBar: AppBar(title: const Text('flutter_ar_placement')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_status),
            const SizedBox(height: 16),
            TextField(
              controller: _modelPath,
              decoration: const InputDecoration(
                labelText: 'Local GLB path',
                helperText: 'Cached on-device file (e.g. app cache/downloads)',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: supported == true ? _openAr : null,
              child: const Text('Open AR placement'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _refreshSupport,
              child: const Text('Re-check support'),
            ),
            const Spacer(),
            const Text(
              'Android (ARCore) and iOS (ARKit): tap a detected surface to '
              'place the local GLB model. The AR view asks for the camera '
              'permission and platform AR availability on first use.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArScreen extends StatelessWidget {
  const _ArScreen({required this.controller, required this.modelPath});

  final FlutterArPlacementController controller;
  final String modelPath;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AR placement')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          ArPlacementView(
            modelPath: modelPath,
            controller: controller,
            options: const ArPlacementOptions(scale: 0.5),
            onModelPlaced: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Model placed')),
            ),
            onError: (error) => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('AR error: $error')),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: ValueListenableBuilder<bool>(
              valueListenable: controller.modelPlaced,
              builder: (_, placed, _) => FilledButton(
                onPressed: () => controller.reset(),
                child: Text(placed ? 'Tap to place again' : 'Reset'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
