import 'package:flutter_test/flutter_test.dart';
import 'package:gumbox_ui/gumbox_ui.dart';

void main() {
  testWidgets('Customer app renders sign-in and navigates demo tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GumboxApp(isVendor: false));
    expect(find.text('Book with Gumbox'), findsOneWidget);

    final enterBtn = find.text('Enter demo');
    await tester.ensureVisible(enterBtn);
    await tester.pumpAndSettle();
    await tester.tap(enterBtn);
    await tester.pumpAndSettle();

    expect(find.text('What needs fixing?'), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);

    await tester.tap(find.text('Bookings'));
    await tester.pumpAndSettle();
    expect(find.text('My bookings'), findsOneWidget);

    await tester.tap(find.text('Membership'));
    await tester.pumpAndSettle();
    expect(find.text('Gumbox Plus'), findsOneWidget);

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('My account'), findsOneWidget);
  });
}
