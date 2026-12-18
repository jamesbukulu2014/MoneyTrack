import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneytrack/app.dart';
import 'package:moneytrack/data/repository.dart';
import 'package:moneytrack/services/bill_notifier.dart';
import 'package:moneytrack/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Get Started creates an account and the balance is still there later', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await tester.pumpWidget(MoneyTrackApp(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Get Started'), findsOneWidget);
    await tester.tap(find.byKey(const Key('get-started')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('name-field')), 'Amina Juma');
    await tester.tap(find.byKey(const Key('create-account')));
    await tester.pumpAndSettle();

    expect(find.textContaining('TZS 0'), findsWidgets);
    expect(find.text('No spending yet today.'), findsOneWidget);

    final restarted = AppController(
      repository: AppRepository(),
      notifier: NoopBillNotifier(),
    );
    await restarted.load();
    expect(restarted.data.profile.onboarded, isTrue, reason: restarted.data.profile.name);
    expect(restarted.ready, isTrue);
    await tester.pumpWidget(MoneyTrackApp(controller: restarted));
    await tester.pump();
    expect(find.textContaining('TZS 0'), findsWidgets);
    expect(find.text('No spending yet today.'), findsOneWidget);
    expect(find.text('Get Started'), findsNothing);
  });
}
