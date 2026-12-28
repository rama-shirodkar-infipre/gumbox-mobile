import 'package:flutter_test/flutter_test.dart';
import 'package:gumbox_ui/gumbox_ui.dart';

void main() {
  testWidgets('Vendor app renders sign-in and navigates demo tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GumboxApp(isVendor: true));
    expect(find.text('Manage your service jobs'), findsOneWidget);

    final enterBtn = find.text('Enter demo');
    await tester.ensureVisible(enterBtn);
    await tester.pumpAndSettle();
    await tester.tap(enterBtn);
    await tester.pumpAndSettle();

    expect(find.text('Upcoming jobs'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);

    await tester.tap(find.text('Jobs'));
    await tester.pumpAndSettle();
    expect(find.text('Assigned visits are ready to fulfil.'), findsOneWidget);

    await tester.tap(find.text('Availability'));
    await tester.pumpAndSettle();
    expect(find.text('Set working hours'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Services & rates'), findsOneWidget);
    expect(find.text('Earnings'), findsOneWidget);
    expect(find.text('Subscriptions'), findsOneWidget);
    expect(find.text('Application status'), findsOneWidget);
  });
}
