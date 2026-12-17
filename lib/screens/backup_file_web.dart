import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import '../services/backup_service.dart';

Future<XFile> backupFile(Uint8List bytes, {String name = backupFileName}) async {
  return XFile.fromData(
    bytes,
    mimeType: backupMimeType,
    name: name,
  );
}

Future<Uint8List?> readBackupFile(String? path) async => null;
