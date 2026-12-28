import 'package:flutter_test/flutter_test.dart';
import 'package:gumbox_ui/gumbox_ui.dart';

void main() {
  testWidgets('Customer app renders live sign-in screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GumboxApp(isVendor: false));

    expect(find.text('Book with Gumbox'), findsOneWidget);
    expect(find.text('API base URL'), findsOneWidget);
    expect(find.text('vedcustomer@gmail.com'), findsOneWidget);
    expect(find.text('Sign in'), findsNWidgets(2)); // heading + button
    expect(find.text('Create free account'), findsOneWidget);
    expect(find.text('Demo mode'), findsNothing);
    expect(find.text('Reset demo'), findsNothing);
  });
}
