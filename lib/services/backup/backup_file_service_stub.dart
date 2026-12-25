import 'backup_file_api.dart';

BackupFileService createBackupFileService() => _StubBackupFileService();

class _StubBackupFileService implements BackupFileService {
  @override
  Future<bool> exportBackup(Stream<List<int>> contents) async => false;

  @override
  Future<List<int>?> importBackup() async => null;
}
