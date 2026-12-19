import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:flutter_ar_placement/flutter_ar_placement.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('isSupported returns a bool', (tester) async {
    final supported = await FlutterArPlacement.isSupported();
    expect(supported, isA<bool>());
  });
}
