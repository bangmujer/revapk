/// Bounded, read-only ZIP index for APK auditing. Never extracts files.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// ZIP central-directory metadata; CRC is a change indicator, not a signature.
class AuditEntry {
  const AuditEntry(this.name, this.size, this.compressedSize, this.crc,
      this.method, this.offset, this.flags);
  final String name;
  final int size, compressedSize, crc, method, offset, flags;

  bool get isDirectory => name.endsWith('/');
}

/// Reads ordinary single-disk, non-ZIP64 APKs with explicit resource limits.
class ApkArchive {
  ApkArchive._(this._file, this.entries, this._centralOffset);
  final RandomAccessFile _file;
  final List<AuditEntry> entries;
  final int _centralOffset;
  static const maxEntries = 30000;
  static const maxIndexBytes = 24 * 1024 * 1024;
  static const maxReadBytes = 16 * 1024 * 1024;
  static const _endSignature = 0x06054b50;
  static const _centralSignature = 0x02014b50;
  static const _localSignature = 0x04034b50;

  /// Opens and validates the central directory; closes on any parse failure.
  static ApkArchive open(String path) {
    final file = File(path).openSync();
    try {
      final length = file.lengthSync();
      final tailLength = min(length, 65557);
      final tail = _read(file, length - tailLength, tailLength);
      final end = ByteData.sublistView(tail);
      var eocd = -1;
      for (var i = tail.length - 22; i >= 0; i--) {
        if (_u32(end, i) == _endSignature &&
            i + 22 + _u16(end, i + 20) == tail.length) {
          eocd = i;
          break;
        }
      }
      if (eocd < 0) throw const FormatException('ZIP end record missing');
      final count = _u16(end, eocd + 10);
      final size = _u32(end, eocd + 12);
      final offset = _u32(end, eocd + 16);
      if (_u16(end, eocd + 4) != 0 ||
          _u16(end, eocd + 6) != 0 ||
          _u16(end, eocd + 8) != count ||
          count > maxEntries || size > maxIndexBytes ||
          offset + size > length - tailLength + eocd) {
        throw const FormatException('Unsupported or oversized ZIP directory');
      }
      final bytes = _read(file, offset, size);
      final data = ByteData.sublistView(bytes);
      final entries = <AuditEntry>[];
      final names = <String>{};
      var p = 0;
      for (var i = 0; i < count; i++) {
        if (p + 46 > size || _u32(data, p) != _centralSignature) {
          throw const FormatException('Invalid ZIP entry');
        }
        final nameLength = _u16(data, p + 28);
        final end = p + 46 + nameLength +
            _u16(data, p + 30) + _u16(data, p + 32);
        if (nameLength == 0 || end > size || _u16(data, p + 34) != 0) {
          throw const FormatException('Invalid ZIP filename or disk');
        }
        final name = utf8.decode(bytes.sublist(p + 46, p + 46 + nameLength));
        if (!_safeName(name) || !names.add(name)) {
          throw const FormatException('Unsafe or duplicate ZIP path');
        }
        final entry = AuditEntry(name, _u32(data, p + 24),
            _u32(data, p + 20), _u32(data, p + 16), _u16(data, p + 10),
            _u32(data, p + 42), _u16(data, p + 8));
        if (entry.offset + 30 > offset ||
            entry.size == 0xffffffff || entry.compressedSize == 0xffffffff) {
          throw const FormatException('Invalid or ZIP64 entry');
        }
        entries.add(entry);
        p = end;
      }
      if (p != size) throw const FormatException('Unexpected ZIP directory data');
      return ApkArchive._(file, List.unmodifiable(entries), offset);
    } catch (_) {
      file.closeSync();
      rethrow;
    }
  }

  /// Read one bounded entry. Uses a bounded streaming inflater for deflate.
  Uint8List read(AuditEntry entry, {int limit = maxReadBytes}) {
    if (limit < 0 || limit > maxReadBytes || entry.size > limit ||
        entry.compressedSize > maxReadBytes || (entry.flags & 1) != 0) {
      throw const FormatException('Entry exceeds read limit or is encrypted');
    }
    final header = ByteData.sublistView(_read(_file, entry.offset, 30));
    if (_u32(header, 0) != _localSignature ||
        _u16(header, 8) != entry.method ||
        (_u16(header, 6) & 1) != 0) {
      throw const FormatException('Invalid local ZIP header');
    }
    final nameLength = _u16(header, 26);
    final start = entry.offset + 30 + nameLength + _u16(header, 28);
    if (start + entry.compressedSize > _centralOffset ||
        utf8.decode(_read(_file, entry.offset + 30, nameLength)) != entry.name) {
      throw const FormatException('Mismatched local ZIP entry');
    }
    final compressed = _read(_file, start, entry.compressedSize);
    Uint8List output;
    switch (entry.method) {
      case 0:
        output = compressed;
      case 8:
        final sink = _BoundedBytes(entry.size);
        final decoder = ZLibDecoder(raw: true).startChunkedConversion(sink);
        for (var i = 0; i < compressed.length; i += 4096) {
          decoder.add(compressed.sublist(i, min(i + 4096, compressed.length)));
        }
        decoder.close();
        output = sink.bytes.takeBytes();
      default:
        throw const FormatException('Unsupported ZIP compression');
    }
    if (output.length != entry.size || _crc32(output) != entry.crc) {
      throw const FormatException('ZIP size or CRC mismatch');
    }
    return output;
  }

  /// Releases the underlying archive file.
  void close() => _file.closeSync();

  static bool _safeName(String name) =>
      !name.startsWith('/') && !name.contains('\\') &&
      !name.contains('\u0000') && !name.contains(':') &&
      !name.split('/').any((p) => p == '..' || p == '.');

  static Uint8List _read(RandomAccessFile file, int offset, int size) {
    file.setPositionSync(offset);
    final data = file.readSync(size);
    if (data.length != size) throw const FormatException('Truncated ZIP');
    return data;
  }

  static int _u16(ByteData d, int p) => d.getUint16(p, Endian.little);
  static int _u32(ByteData d, int p) => d.getUint32(p, Endian.little);

  static final List<int> _crcTable = List.generate(256, (n) {
    var crc = n;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xedb88320 : crc >> 1;
    }
    return crc;
  });

  static int _crc32(Uint8List data) {
    var crc = 0xffffffff;
    for (final byte in data) {
      crc = (crc >> 8) ^ _crcTable[(crc ^ byte) & 0xff];
    }
    return crc ^ 0xffffffff;
  }
}

class _BoundedBytes implements Sink<List<int>> {
  _BoundedBytes(this.limit);
  final int limit;
  final bytes = BytesBuilder();
  @override
  void add(List<int> data) {
    if (bytes.length + data.length > limit) {
      throw const FormatException('Inflated ZIP entry exceeds declared limit');
    }
    bytes.add(data);
  }
  @override
  void close() {}
}
