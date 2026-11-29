import 'package:flutter_test/flutter_test.dart';
import 'package:bigfoot/main.dart';

void main() {
  testWidgets('BigFoot launches successfully', (tester) async {
    await tester.pumpWidget(const BigFootApp());

    expect(find.text('Welcome to BigFoot!'), findsOneWidget);
  });

  testWidgets('Navigation opens all five screens', (tester) async {
    await tester.pumpWidget(const BigFootApp());

    await tester.tap(find.text('Trails'));
    await tester.pumpAndSettle();
    expect(find.text('Add or Edit Trail'), findsOneWidget);

    await tester.tap(find.text('Track'));
    await tester.pumpAndSettle();
    expect(find.text('Record your outdoor adventures.'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('History & Insights'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Manage your profile and preferences.'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to BigFoot!'), findsOneWidget);
  });
}
