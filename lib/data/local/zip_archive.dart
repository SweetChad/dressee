import 'dart:convert';
import 'dart:typed_data';
import 'package:dressee/l10n/l10n.dart';


/// Minimal ZIP writer/reader for the backup archive.
///
/// Only the "store" method is used: photos are already compressed and the
/// JSON files are small, so skipping compression keeps the format simple and
/// lets the archive be written as a stream without external packages.

/// Computes the standard ZIP CRC-32 of [data].
int crc32(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final byte in data) {
    crc = _crcTable[(crc ^ byte) & 0xFF] ^ (crc >>> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

final List<int> _crcTable = List<int>.generate(256, (index) {
  var value = index;
  for (var bit = 0; bit < 8; bit++) {
    value = (value & 1) != 0 ? 0xEDB88320 ^ (value >>> 1) : value >>> 1;
  }
  return value;
});

/// Incrementally builds a ZIP archive, emitting local headers and file data
/// as soon as each entry is added.
class ZipStreamEncoder {
  ZipStreamEncoder({DateTime? timestamp})
    : _timestamp = timestamp ?? DateTime.now();

  final DateTime _timestamp;
  final BytesBuilder _centralDirectory = BytesBuilder(copy: false);
  int _offset = 0;
  int _entryCount = 0;

  /// Emits one stored file entry named [name] with [data].
  Stream<List<int>> addFile(String name, List<int> data) async* {
    final nameBytes = utf8.encode(name);
    if (nameBytes.length > 0xFFFF) {
      throw ArgumentError.value(name, 'name', 'ZIP entry name is too long');
    }
    final bytes = data is Uint8List ? data : Uint8List.fromList(data);
    final checksum = crc32(bytes);
    final localOffset = _offset;
    final header = _buildLocalHeader(nameBytes, checksum, bytes.length);
    _centralDirectory.add(
      _buildCentralHeader(nameBytes, checksum, bytes.length, localOffset),
    );
    yield header;
    _offset += header.length;
    const chunkSize = 64 * 1024;
    for (var start = 0; start < bytes.length; start += chunkSize) {
      final end = start + chunkSize < bytes.length
          ? start + chunkSize
          : bytes.length;
      final chunk = Uint8List.sublistView(bytes, start, end);
      yield chunk;
      _offset += chunk.length;
    }
    _entryCount += 1;
  }

  /// Emits the central directory and the end-of-central-directory record.
  Uint8List finish() {
    final central = _centralDirectory.takeBytes();
    final end = ByteData(22)
      ..setUint32(0, 0x06054b50, Endian.little)
      ..setUint16(4, 0, Endian.little)
      ..setUint16(6, 0, Endian.little)
      ..setUint16(8, _entryCount, Endian.little)
      ..setUint16(10, _entryCount, Endian.little)
      ..setUint32(12, central.length, Endian.little)
      ..setUint32(16, _offset, Endian.little)
      ..setUint16(20, 0, Endian.little);
    final result = Uint8List(central.length + 22);
    result.setRange(0, central.length, central);
    result.setRange(
      central.length,
      result.length,
      end.buffer.asUint8List(),
    );
    return result;
  }

  int get _dosTime =>
      ((_timestamp.hour & 0x1F) << 11) |
      ((_timestamp.minute & 0x3F) << 5) |
      ((_timestamp.second ~/ 2) & 0x1F);

  int get _dosDate {
    final year = _timestamp.year < 1980
        ? 0
        : (_timestamp.year - 1980).clamp(0, 127);
    return (year << 9) | ((_timestamp.month & 0x0F) << 5) | (_timestamp.day & 0x1F);
  }

  Uint8List _buildLocalHeader(List<int> name, int checksum, int size) {
    final header = Uint8List(30 + name.length);
    final data = ByteData.sublistView(header);
    data.setUint32(0, 0x04034b50, Endian.little);
    data.setUint16(4, 20, Endian.little);
    data.setUint16(6, 0x0800, Endian.little);
    data.setUint16(8, 0, Endian.little);
    data.setUint16(10, _dosTime, Endian.little);
    data.setUint16(12, _dosDate, Endian.little);
    data.setUint32(14, checksum, Endian.little);
    data.setUint32(18, size, Endian.little);
    data.setUint32(22, size, Endian.little);
    data.setUint16(26, name.length, Endian.little);
    data.setUint16(28, 0, Endian.little);
    header.setRange(30, header.length, name);
    return header;
  }

  Uint8List _buildCentralHeader(
    List<int> name,
    int checksum,
    int size,
    int localOffset,
  ) {
    final header = Uint8List(46 + name.length);
    final data = ByteData.sublistView(header);
    data.setUint32(0, 0x02014b50, Endian.little);
    data.setUint16(4, 20, Endian.little);
    data.setUint16(6, 20, Endian.little);
    data.setUint16(8, 0x0800, Endian.little);
    data.setUint16(10, 0, Endian.little);
    data.setUint16(12, _dosTime, Endian.little);
    data.setUint16(14, _dosDate, Endian.little);
    data.setUint32(16, checksum, Endian.little);
    data.setUint32(20, size, Endian.little);
    data.setUint32(24, size, Endian.little);
    data.setUint16(28, name.length, Endian.little);
    data.setUint16(30, 0, Endian.little);
    data.setUint16(32, 0, Endian.little);
    data.setUint16(34, 0, Endian.little);
    data.setUint16(36, 0, Endian.little);
    data.setUint32(38, 0, Endian.little);
    data.setUint32(42, localOffset, Endian.little);
    header.setRange(46, header.length, name);
    return header;
  }
}

/// Reads a stored ZIP archive into a map of entry name to bytes.
///
/// Returned buffers are views into [source], so importing does not copy the
/// whole archive. Deflated or encrypted entries are rejected because this app
/// only writes stored archives.
Map<String, Uint8List> readZipArchive(Uint8List source) {
  if (source.length < 22) {
    throw FormatException(appStrings.backupArchiveCorrupt);
  }
  final data = ByteData.sublistView(source);
  var endOffset = -1;
  final minOffset = source.length - 22 - 0xFFFF;
  for (
    var offset = source.length - 22;
    offset >= (minOffset < 0 ? 0 : minOffset);
    offset--
  ) {
    if (data.getUint32(offset, Endian.little) == 0x06054b50) {
      endOffset = offset;
      break;
    }
  }
  if (endOffset < 0) {
    throw FormatException(appStrings.backupArchiveCorrupt);
  }
  final disk = data.getUint16(endOffset + 4, Endian.little);
  final directoryDisk = data.getUint16(endOffset + 6, Endian.little);
  final entriesOnDisk = data.getUint16(endOffset + 8, Endian.little);
  final totalEntries = data.getUint16(endOffset + 10, Endian.little);
  final directorySize = data.getUint32(endOffset + 12, Endian.little);
  final directoryOffset = data.getUint32(endOffset + 16, Endian.little);
  if (disk != 0 ||
      directoryDisk != 0 ||
      entriesOnDisk != totalEntries ||
      directoryOffset + directorySize > source.length) {
    throw FormatException(appStrings.backupArchiveCorrupt);
  }

  final entries = <String, Uint8List>{};
  var position = directoryOffset;
  for (var index = 0; index < totalEntries; index++) {
    if (position + 46 > source.length ||
        data.getUint32(position, Endian.little) != 0x02014b50) {
      throw FormatException(appStrings.backupArchiveCorrupt);
    }
    final flags = data.getUint16(position + 8, Endian.little);
    final method = data.getUint16(position + 10, Endian.little);
    final checksum = data.getUint32(position + 16, Endian.little);
    final compressedSize = data.getUint32(position + 20, Endian.little);
    final uncompressedSize = data.getUint32(position + 24, Endian.little);
    final nameLength = data.getUint16(position + 28, Endian.little);
    final extraLength = data.getUint16(position + 30, Endian.little);
    final commentLength = data.getUint16(position + 32, Endian.little);
    final localOffset = data.getUint32(position + 42, Endian.little);
    final nameStart = position + 46;
    final nameEnd = nameStart + nameLength;
    if (nameEnd > source.length) {
      throw FormatException(appStrings.backupArchiveCorrupt);
    }
    final name = utf8.decode(
      Uint8List.sublistView(source, nameStart, nameEnd),
    );
    position = nameEnd + extraLength + commentLength;
    if (position > source.length) {
      throw FormatException(appStrings.backupArchiveCorrupt);
    }
    if ((flags & 0x1) != 0) {
      throw FormatException(appStrings.zipEncryptedUnsupported);
    }
    if (method != 0) {
      throw FormatException(appStrings.zipCompressionUnsupported);
    }
    if (compressedSize != uncompressedSize) {
      throw FormatException(appStrings.backupArchiveCorrupt);
    }
    if (name.endsWith('/')) {
      continue;
    }
    if (localOffset + 30 > source.length ||
        data.getUint32(localOffset, Endian.little) != 0x04034b50) {
      throw FormatException(appStrings.backupArchiveCorrupt);
    }
    final localNameLength = data.getUint16(localOffset + 26, Endian.little);
    final localExtraLength = data.getUint16(localOffset + 28, Endian.little);
    final dataStart = localOffset + 30 + localNameLength + localExtraLength;
    final dataEnd = dataStart + compressedSize;
    if (dataEnd > source.length) {
      throw FormatException(appStrings.backupArchiveCorrupt);
    }
    final bytes = Uint8List.sublistView(source, dataStart, dataEnd);
    if (crc32(bytes) != checksum) {
      throw FormatException(appStrings.backupArchiveCorrupt);
    }
    if (entries.containsKey(name)) {
      throw FormatException(appStrings.backupArchiveCorrupt);
    }
    entries[name] = bytes;
  }
  return entries;
}
