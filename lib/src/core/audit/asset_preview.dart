/// Bounded, read-only local preview of selected assets. No web rendering.
library;

import 'dart:convert';
import 'dart:typed_data';
import 'apk_archive.dart';

class AssetPreview {
  const AssetPreview({required this.name, required this.size,
    this.text, this.png, this.redactedLines = 0});
  final String name;
  final int size, redactedLines;
  final String? text;
  final Uint8List? png;

  static const maxText = 128 * 1024;
  static const maxPng = 2 * 1024 * 1024;

  static bool _assetPath(String name) => name.startsWith('assets/') ||
    name.startsWith('res/raw/') || name.startsWith('res/drawable') ||
    name.startsWith('res/mipmap');

  static bool _textPath(String name) => _assetPath(name) &&
    (RegExp(r'\.(js|jsbundle|json|txt|css|html|xml|md)$',caseSensitive:false).hasMatch(name) ||
      name.endsWith('index.android.bundle'));

  static bool supports(AuditEntry entry) => !entry.isDirectory &&
    ((_textPath(entry.name) && entry.size <= maxText) ||
      (_assetPath(entry.name) && entry.name.toLowerCase().endsWith('.png') && entry.size <= maxPng));

  static final _sensitivePath = RegExp(r'(credential|private[_-]?key|secret|password|keystore|\.env)(?:[./_-]|$)',caseSensitive:false);
  static final _sensitive = RegExp(
    r'api[_-]?key|client[_-]?secret|access[_-]?token|refresh[_-]?token|password|private[_-]?key|authorization\s*[:=]|bearer\s+|AKIA[A-Z0-9]{16}|gh[opsu]_[A-Za-z0-9]+|sk-[A-Za-z0-9_-]{12,}|eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+',
    caseSensitive:false,
  );

  /// Conservative line suppression for known credential indicators. This
  /// cannot detect every sensitive value; no unredacted view or export.
  static (String, int) redact(String text) {
    final lines = text.split('\n');
    if (RegExp(r'-----BEGIN (?:[A-Z ]+ )?PRIVATE KEY-----').hasMatch(text)) {
      return ('[Konten disembunyikan: marker private key]', lines.length);
    }
    var redacted = 0;
    final sanitized = lines.map((line) {
      if (_sensitive.hasMatch(line)) {
        redacted++;
        return '[Baris disembunyikan: indikasi kredensial]';
      }
      return line;
    }).join('\n');
    return (sanitized, redacted);
  }

  /// Re-open archive and match the selected entry's name, CRC and size.
  /// This is a content integrity check, not signature authentication.
  static AssetPreview read((String, AuditEntry) request) {
    final (path, expected) = request;
    if (!supports(expected) || _sensitivePath.hasMatch(expected.name)) {
      throw const FormatException('Tipe, path, atau ukuran preview tidak didukung.');
    }
    final archive = ApkArchive.open(path);
    try {
      final matches = archive.entries.where((entry) => entry.name == expected.name);
      if (matches.length != 1 || matches.single.crc != expected.crc ||
          matches.single.size != expected.size || !supports(matches.single)) {
        throw const FormatException('Entri berubah. Audit ulang APK.');
      }
      final entry = matches.single;
      if (entry.name.toLowerCase().endsWith('.png')) {
        final bytes = archive.read(entry,limit:maxPng);
        _validatePngHeader(bytes);
        return AssetPreview(name:entry.name,size:entry.size,png:bytes);
      }
      final bytes = archive.read(entry,limit:maxText);
      final decoded = utf8.decode(bytes);
      if (decoded.contains('\u0000')) {
        throw const FormatException('Konten bukan teks UTF-8.');
      }
      final (text,count) = redact(decoded);
      return AssetPreview(name:entry.name,size:entry.size,text:text,redactedLines:count);
    } finally {
      archive.close();
    }
  }

  static void _validatePngHeader(Uint8List bytes) {
    const magic = [137,80,78,71,13,10,26,10];
    if (bytes.length < 33 ||
        List.generate(8,(i)=>bytes[i]).asMap().entries.any((e)=>e.value!=magic[e.key])) {
      throw const FormatException('Header PNG tidak valid.');
    }
    final view = ByteData.sublistView(bytes);
    final width = view.getUint32(16), height = view.getUint32(20);
    if (view.getUint32(8)!=13 || view.getUint32(12)!=0x49484452 ||
        width<1 || height<1 || width>4096 || height>4096 || width*height>8000000) {
      throw const FormatException('Dimensi PNG tidak didukung.');
    }
  }
}
