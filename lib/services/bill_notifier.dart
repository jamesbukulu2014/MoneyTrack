import '../models/models.dart';

abstract class BillNotifier {
  Future<void> init({void Function(String? payload)? onTap});

  Future<bool> requestPermission();

  Future<void> sync(AppData data);
}

class NoopBillNotifier implements BillNotifier {
  @override
  Future<void> init({void Function(String? payload)? onTap}) async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> sync(AppData data) async {}
}
