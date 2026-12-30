import 'package:flutter_test/flutter_test.dart';
import 'package:linkora/app/linkora_app.dart';

void main() {
  testWidgets('Linkora foundation renders the main navigation',
      (tester) async {
    await tester.pumpWidget(const LinkoraApp());

    expect(find.text('Linkora'), findsOneWidget);
    expect(find.text('Chats'), findsOneWidget);
    expect(find.text('Updates'), findsOneWidget);
    expect(find.text('Calls'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Your conversations start here'), findsOneWidget);
  });

  testWidgets('navigation switches to the Updates section', (tester) async {
    await tester.pumpWidget(const LinkoraApp());

    await tester.tap(find.text('Updates').last);
    await tester.pumpAndSettle();

    expect(find.text('Status updates from people you connect with will appear here.'),
        findsOneWidget);
  });
}
