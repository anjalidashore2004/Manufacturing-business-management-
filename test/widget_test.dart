import 'package:flutter_test/flutter_test.dart';
import 'package:osswal/app/app.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('Osswal app loads successfully', (WidgetTester tester) async {
    // Set desktop screen size
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(const OsswalApp());

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('OSSWAL'), findsOneWidget);

    // Reset screen size
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });
}
