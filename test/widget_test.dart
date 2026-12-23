import 'package:cartz_link/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shows the ERP host login screen when there is no session',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const CartzLinkApp(initialSession: null));
    await tester.pump();

    expect(find.text('CARTZ Link - ERP LOGIN'), findsOneWidget);
    expect(find.text('ERP Host'), findsOneWidget);
  });
}
