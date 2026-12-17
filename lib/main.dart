import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'data/repository.dart';
import 'services/bill_notifier.dart';
import 'services/local_bill_notifier.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final BillNotifier notifier = kIsWeb ? NoopBillNotifier() : LocalBillNotifier();
  final controller = AppController(
    repository: AppRepository(),
    notifier: notifier,
  );
  if (notifier is LocalBillNotifier) {
    await notifier.init(onTap: controller.queueNotification);
  }
  runApp(MoneyTrackApp(controller: controller));
}
