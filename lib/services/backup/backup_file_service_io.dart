import 'package:flutter/services.dart';

import 'backup_file_api.dart';

BackupFileService createBackupFileService() => _IoBackupFileService();

class _IoBackupFileService implements BackupFileService {
  static const _channel = MethodChannel('dressee/backup_files');

  @override
  Future<bool> exportBackup(Stream<List<int>> contents) async {
    final started = await _channel.invokeMethod<bool>('export') ?? false;
    if (!started) return false;
    try {
      await for (final chunk in contents) {
        await _channel.invokeMethod<void>('writeChunk', <String, Object>{
          'bytes': chunk is Uint8List ? chunk : Uint8List.fromList(chunk),
        });
      }
      return await _channel.invokeMethod<bool>('finishExport') ?? false;
    } on Object {
      try {
        await _channel.invokeMethod<void>('abortExport');
      } on Object {
        // The native side may already have closed the stream.
      }
      return false;
    }
  }

  @override
  Future<List<int>?> importBackup() async {
    return _channel.invokeMethod<Uint8List>('import');
  }
}
