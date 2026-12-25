abstract interface class BackupFileService {
  /// Streams a backup archive into a user-selected file.
  ///
  /// Returns false when the user cancels or the destination cannot be written.
  Future<bool> exportBackup(Stream<List<int>> contents);

  /// Reads a user-selected backup file, or null if the user cancels.
  Future<List<int>?> importBackup();
}
