/// Read-only Android binary XML (AXML) manifest metadata parser.
library;

import 'dart:convert';
import 'dart:typed_data';

/// Selected facts from manifest element attributes. No resource resolving.
class ManifestFacts {
  const ManifestFacts({
    this.packageName, this.versionName, this.versionCode, this.minSdk,
    this.targetSdk, this.maxSdk, this.debuggable, this.cleartext,
    this.allowBackup, this.permissions = const [], this.components = const [],
    this.libraries = const [], this.features = const [],
  });
  final String? packageName, versionName, versionCode;
  final int? minSdk, targetSdk, maxSdk;
  final bool? debuggable, cleartext, allowBackup;
  final List<String> permissions, components, libraries, features;

  /// JSON-compatible metadata for report export.
  Map<String, Object?> toJson() => {
    'package': packageName, 'versionName': versionName, 'versionCode': versionCode,
    'minSdk': minSdk, 'targetSdk': targetSdk, 'maxSdk': maxSdk,
    'debuggable': debuggable, 'usesCleartextTraffic': cleartext,
    'allowBackup': allowBackup, 'permissions': permissions,
    'components': components, 'libraries': libraries, 'features': features,
  };
}

/// Reads ordinary compiled Android manifests, refusing invalid chunk bounds.
class ManifestReader {
  static const _none = 0xffffffff;
  static const _maxStrings = 100000;
  static const _androidNs = 'http://schemas.android.com/apk/res/android';

  /// Decode package, SDK, permission, library and component attributes.
  static ManifestFacts read(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    if (bytes.length < 8 || _u16(d, 0) != 3 || _u16(d, 2) != 8 ||
        _u32(d, 4) != bytes.length) {
      throw const FormatException('Not a compiled Android XML document');
    }
    List<String>? pool;
    final root = <String, String>{}, sdk = <String, String>{},
        app = <String, String>{};
    final perms = <String>{}, components = <String>{}, libs = <String>{},
        features = <String>{};
    var sawManifest = false;
    var p = 8;
    while (p < bytes.length) {
      if (p + 8 > bytes.length) throw const FormatException('Truncated AXML');
      final kind = _u16(d, p), header = _u16(d, p + 2), size = _u32(d, p + 4);
      if (header < 8 || size < header || p + size > bytes.length) {
        throw const FormatException('Invalid AXML chunk size');
      }
      if (kind == 1) {
        pool = _stringPool(d, p, header, size);
      } else if (kind == 0x0102) {
        if (pool == null || header < 16 || p + header + 20 > p + size) {
          throw const FormatException('Invalid AXML element');
        }
        final ext = p + header;
        final name = _str(pool, _u32(d, ext + 4));
        final start = ext + _u16(d, ext + 8);
        final attrSize = _u16(d, ext + 10), count = _u16(d, ext + 12);
        if (start < ext + 20 || attrSize < 20 ||
            start + count * attrSize > p + size) {
          throw const FormatException('Invalid AXML attributes');
        }
        final attrs = <String, String>{};
        for (var i = 0; i < count; i++) {
          final a = start + i * attrSize;
          final namespace = _str(pool, _u32(d, a));
          final key = _str(pool, _u32(d, a + 4));
          if (key == null || (namespace != null && namespace != _androidNs)) {
            continue;
          }
          final raw = _str(pool, _u32(d, a + 8));
          if (_u16(d, a + 12) != 8) {
            throw const FormatException('Invalid AXML typed value');
          }
          final type = d.getUint8(a + 15), value = _u32(d, a + 16);
          final decoded = raw ?? switch (type) {
            3 => _str(pool, value),
            0x10 || 0x11 => value.toString(),
            0x12 => value == 0 ? 'false' : 'true',
            1 => '@0x${value.toRadixString(16)}',
            _ => null,
          };
          if (decoded != null) attrs[key] = decoded;
        }
        final declared = attrs['name'];
        switch (name) {
          case 'manifest':
            sawManifest = true;
            root.addAll(attrs);
          case 'uses-sdk':
            sdk.addAll(attrs);
          case 'application':
            app.addAll(attrs);
          case 'uses-permission':
          case 'uses-permission-sdk-23':
            if (declared != null) perms.add(declared);
          case 'activity':
          case 'activity-alias':
          case 'service':
          case 'receiver':
          case 'provider':
            if (declared != null) components.add('$name: $declared');
          case 'uses-library':
          case 'uses-native-library':
            if (declared != null) libs.add(declared);
          case 'uses-feature':
            if (declared != null) features.add(declared);
        }
      }
      p += size;
    }
    if (!sawManifest) throw const FormatException('Manifest element missing');
    return ManifestFacts(
      packageName: root['package'], versionName: root['versionName'],
      versionCode: root['versionCode'], minSdk: int.tryParse(sdk['minSdkVersion'] ?? ''),
      targetSdk: int.tryParse(sdk['targetSdkVersion'] ?? ''),
      maxSdk: int.tryParse(sdk['maxSdkVersion'] ?? ''),
      debuggable: _bool(app['debuggable']), cleartext: _bool(app['usesCleartextTraffic']),
      allowBackup: _bool(app['allowBackup']), permissions: perms.toList()..sort(),
      components: components.toList()..sort(), libraries: libs.toList()..sort(),
      features: features.toList()..sort(),
    );
  }

  static bool? _bool(String? value) => switch (value) {
    'true' => true, 'false' => false, _ => null,
  };

  static List<String> _stringPool(ByteData d, int p, int header, int size) {
    if (header < 28) throw const FormatException('Invalid string pool header');
    final count = _u32(d, p + 8), flags = _u32(d, p + 16);
    final start = p + _u32(d, p + 20), end = p + size;
    if (count > _maxStrings || p + header + count * 4 > start || start > end) {
      throw const FormatException('Invalid string pool size');
    }
    final result = <String>[];
    var decodedUnits = 0;
    for (var i = 0; i < count; i++) {
      var s = start + _u32(d, p + header + i * 4);
      if (s >= end) throw const FormatException('String offset out of bounds');
      if ((flags & 0x100) != 0) {
        // UTF-8 pool: UTF-16 length, UTF-8 byte length, bytes, NUL.
        final first = _len8(d, s, end); s += first.$2;
        final length = _len8(d, s, end); s += length.$2;
        if (s + length.$1 >= end || d.getUint8(s + length.$1) != 0) {
          throw const FormatException('Truncated UTF-8 string');
        }
        decodedUnits += length.$1;
        if (decodedUnits > 4 * 1024 * 1024) throw const FormatException('String pool decode budget exceeded');
        result.add(utf8.decode(d.buffer.asUint8List(d.offsetInBytes + s, length.$1)));
      } else {
        if (s + 2 > end) throw const FormatException('Truncated UTF-16 length');
        var length = _u16(d, s); s += 2;
        if ((length & 0x8000) != 0) {
          if (s + 2 > end) throw const FormatException('Truncated UTF-16 length');
          length = ((length & 0x7fff) << 16) | _u16(d, s); s += 2;
        }
        if (s + length * 2 + 2 > end || _u16(d, s + length * 2) != 0) {
          throw const FormatException('Truncated UTF-16 string');
        }
        decodedUnits += length;
        if (decodedUnits > 4 * 1024 * 1024) throw const FormatException('String pool decode budget exceeded');
        result.add(String.fromCharCodes(List.generate(length, (i) => _u16(d, s + i * 2))));
      }
    }
    return result;
  }

  static (int, int) _len8(ByteData d, int p, int end) {
    if (p >= end) throw const FormatException('Truncated UTF-8 length');
    final first = d.getUint8(p);
    if ((first & 0x80) == 0) return (first, 1);
    if (p + 1 >= end) throw const FormatException('Truncated UTF-8 length');
    return (((first & 0x7f) << 8) | d.getUint8(p + 1), 2);
  }

  static String? _str(List<String> pool, int i) {
    if (i == _none) return null;
    if (i >= pool.length) throw const FormatException('Invalid string index');
    return pool[i];
  }
  static int _u16(ByteData d, int p) => d.getUint16(p, Endian.little);
  static int _u32(ByteData d, int p) => d.getUint32(p, Endian.little);
}
