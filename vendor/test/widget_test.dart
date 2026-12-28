import 'package:flutter_test/flutter_test.dart';
import 'package:gumbox_ui/gumbox_ui.dart';

void main() {
  testWidgets('Vendor app renders live sign-in screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GumboxApp(isVendor: true));

    expect(find.text('Manage your service jobs'), findsOneWidget);
    expect(find.text('API base URL'), findsOneWidget);
    expect(find.text('vedvendor@gmail.com'), findsOneWidget);
    expect(find.text('Sign in'), findsNWidgets(2)); // heading + button
    expect(find.text('Register as a vendor'), findsOneWidget);
    expect(find.text('Demo mode'), findsNothing);
    expect(find.text('Reset demo'), findsNothing);
  });
}
