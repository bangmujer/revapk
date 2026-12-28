/// Local APK set inventory and bounded export. Does not merge or install splits.
library;

import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'apk_archive.dart';

class SplitArchiveInfo {
  const SplitArchiveInfo(this.sourceSha256, this.parts);
  final String sourceSha256;
  final List<AuditEntry> parts;

  int get bytes => parts.fold(0, (total, part) => total + part.size);
  bool get canExport => bytes <= SplitArchive.maxTotalExport &&
      parts.every((e) => e.size > 0 && e.size <= ApkArchive.maxReadBytes &&
          e.compressedSize <= ApkArchive.maxReadBytes);
}

class SplitArchive {
  static const maxArchive = 512 * 1024 * 1024;
  static const maxTotalExport = 64 * 1024 * 1024;
  static const maxParts = 32;

  static Future<String> _hash(String path) async =>
      (await sha256.bind(File(path).openRead()).first).toString();

  static Future<SplitArchiveInfo> inspect(String path) async {
    final file = File(path);
    final size = await file.length();
    if (size <= 0 || size > maxArchive) {
      throw const FormatException('Arsip di luar batas 512 MiB.');
    }
    final hash = await _hash(path);
    final archive = ApkArchive.open(path);
    try {
      final parts = archive.entries.where((e) =>
          !e.isDirectory && e.name.toLowerCase().endsWith('.apk')).toList();
      if (parts.isEmpty || parts.length > maxParts ||
          parts.any((e) => e.size <= 0 || (e.flags & 1) != 0 ||
              (e.method != 0 && e.method != 8))) {
        throw const FormatException('Butuh 1–32 entri APK biasa tanpa enkripsi.');
      }
      return SplitArchiveInfo(hash, List.unmodifiable(parts));
    } finally {
      archive.close();
    }
  }

  /// Rechecks source hash, CRC, size and nested ZIP manifest. No signature
  /// verification is claimed: use the desktop apksigner workflow for that.
  static Future<String> export((String, String, String) request) async {
    final (source, expectedHash, parentPath) = request;
    final info = await inspect(source);
    if (info.sourceSha256 != expectedHash || !info.canExport) {
      throw const FormatException('Arsip berubah atau melebihi batas ekspor.');
    }
    final parent = Directory(parentPath);
    await parent.create(recursive: true);
    final directory = await parent.createTemp('apk-set-');
    ApkArchive? archive;
    try {
      archive = ApkArchive.open(source);
      final records = <Map<String, Object>>[];
      for (var i = 0; i < info.parts.length; i++) {
        final part = info.parts[i];
        final current = archive.entries.singleWhere((e) => e.name == part.name);
        if (current.size != part.size || current.crc != part.crc) {
          throw const FormatException('Entri berubah setelah inspeksi.');
        }
        final bytes = archive.read(current);
        // Generated filenames, never original archive paths.
        final name = 'part-${i.toString().padLeft(2, '0')}.apk';
        final output = File('${directory.path}/$name');
        await output.writeAsBytes(bytes, flush: true);
        final nested = ApkArchive.open(output.path);
        try {
          if (!nested.entries.any((e) => e.name == 'AndroidManifest.xml' &&
              !e.isDirectory && e.size > 0)) {
            throw const FormatException('APK bagian tidak memiliki manifest.');
          }
        } finally {
          nested.close();
        }
        records.add({'entry': part.name, 'file': name, 'bytes': bytes.length,
          'sha256': sha256.convert(bytes).toString()});
      }
      if (await _hash(source) != expectedHash) {
        throw const FormatException('Arsip berubah selama ekspor.');
      }
      await File('${directory.path}/apk-set.json').writeAsString(jsonEncode({
        'archiveSha256': expectedHash, 'parts': records,
        'signatureVerified': false, 'merged': false,
      }), flush: true);
      return directory.path;
    } catch (_) {
      await directory.delete(recursive: true);
      rethrow;
    } finally {
      archive?.close();
    }
  }
}
