import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/backup_service.dart';

Future<XFile> backupFile(Uint8List bytes, {String name = backupFileName}) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/$name');
  await file.writeAsBytes(bytes, flush: true);
  return XFile(
    file.path,
    mimeType: backupMimeType,
    name: name,
  );
}

Future<Uint8List?> readBackupFile(String? path) async {
  if (path == null || path.isEmpty) return null;
  return File(path).readAsBytes();
}
