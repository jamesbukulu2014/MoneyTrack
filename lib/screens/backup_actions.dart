import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../state/app_controller.dart';
import '../widgets/ui.dart';
import 'backup_file.dart';

Future<void> shareBackup(BuildContext context, AppController app) async {
  try {
    final bytes = await app.exportBackup();
    final file = await backupFile(bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [file],
        subject: 'MoneyTrack backup',
        title: 'MoneyTrack backup',
      ),
    );
    if (context.mounted) {
      showMessage(context, 'Excel backup ready. Store the file somewhere private.');
    }
  } catch (error) {
    if (context.mounted) showMessage(context, 'Could not export the backup. $error');
  }
}

Future<void> importBackupFile(BuildContext context, AppController app) async {
  try {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.single;
    final Uint8List bytes;
    if (picked.bytes != null) {
      bytes = picked.bytes!;
    } else {
      final read = await readBackupFile(picked.path);
      if (read == null) throw const FormatException('Could not read that file.');
      bytes = read;
    }
    await app.importBackup(bytes);
    if (context.mounted) showMessage(context, 'Backup imported.');
  } on FormatException catch (error) {
    if (context.mounted) showMessage(context, error.message);
  } catch (error) {
    if (context.mounted) showMessage(context, 'Could not import the backup. $error');
  }
}
