import 'backup_service.dart';

PhotoBackupCodec createPlatformBackupPhotoCodec() =>
    const PassthroughPhotoBackupCodec();
