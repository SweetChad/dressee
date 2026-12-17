import 'package:flutter/services.dart';

import 'backup_file_api.dart';

BackupFileService createBackupFileService() => _IoBackupFileService();

class _IoBackupFileService implements BackupFileService {
  static const _channel = MethodChannel('dressee/backup_files');

  @override
  Future<bool> exportBackup(String contents) async {
    return await _channel.invokeMethod<bool>('export', <String, Object>{
          'contents': contents,
        }) ??
        false;
  }

  @override
  Future<String?> importBackup() => _channel.invokeMethod<String>('import');
}
