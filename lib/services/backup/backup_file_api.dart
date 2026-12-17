abstract interface class BackupFileService {
  Future<bool> exportBackup(String contents);

  Future<String?> importBackup();
}
