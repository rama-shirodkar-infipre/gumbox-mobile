import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gumbox_ui/gumbox_ui.dart';

void main() {
  testWidgets('Vendor app renders clean sign-in without server settings',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(540, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GumboxApp(isVendor: true));

    expect(find.text('Manage your service jobs'), findsOneWidget);
    expect(find.text('vedvendor@gmail.com'), findsOneWidget);
    expect(find.text('Sign in'), findsNWidgets(2));
    expect(find.text('Register as a vendor'), findsOneWidget);
    expect(find.text('Server settings'), findsNothing);
    expect(find.text('API base URL'), findsNothing);
  });
}
