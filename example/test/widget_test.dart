import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ar_placement/flutter_ar_placement.dart';
import 'package:flutter_ar_placement_example/main.dart';

void main() {
  testWidgets('home page renders without AR support', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();

    expect(find.text('flutter_ar_placement'), findsOneWidget);
    expect(find.byType(FlutterArPlacementController), findsNothing);
  });
}
