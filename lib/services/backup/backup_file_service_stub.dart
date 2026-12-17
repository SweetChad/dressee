import 'backup_file_api.dart';

BackupFileService createBackupFileService() => _StubBackupFileService();

class _StubBackupFileService implements BackupFileService {
  @override
  Future<bool> exportBackup(String contents) async => false;

  @override
  Future<String?> importBackup() async => null;
}
