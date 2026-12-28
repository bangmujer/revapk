/// Bounded DEX class and method-ID inventory. No bytecode execution.
library;

import 'dart:typed_data';

/// Static references, not a call graph or evidence of invocation.
class DexStructure {
  const DexStructure(this.classes, this.methodRefs, this.categories, this.truncated);
  final List<String> classes;
  final Map<String, List<String>> methodRefs;
  final Map<String, int> categories;
  final bool truncated;
  Map<String, Object> toJson() => {
    'classes': classes, 'methodIdReferences': methodRefs,
    'publicApiCategories': categories, 'truncated': truncated,
  };
}

/// Reads validated DEX index tables, keeping only identifier-shaped strings.
class DexStructureReader {
  static const maxClasses = 400;
  static const maxMethods = 1000;
  static final _descriptor = RegExp(r'^L[A-Za-z0-9_$]+(?:/[A-Za-z0-9_$]+)*;$');
  static final _method = RegExp(r'^(?:[A-Za-z_$][A-Za-z0-9_$]*|<init>|<clinit>)$');

  /// Read class definition and method ID tables from an ordinary DEX.
  static DexStructure read(Uint8List bytes) {
    if (bytes.length < 112 || bytes[0] != 100 || bytes[1] != 101 ||
        bytes[2] != 120 || bytes[3] != 10 || bytes[7] != 0) {
      throw const FormatException('Invalid DEX header');
    }
    final d = ByteData.sublistView(bytes);
    int u32(int offset) => d.getUint32(offset, Endian.little);
    int u16(int offset) => d.getUint16(offset, Endian.little);
    if (u32(32) != bytes.length || u32(36) != 112 || u32(40) != 0x12345678) {
      throw const FormatException('Unsupported DEX header');
    }

    (int, int) table(int header, int width) {
      final count = u32(header), offset = u32(header + 4);
      if (count > 1000000 || (count > 0 &&
          (offset < 112 || offset + count * width > bytes.length))) {
        throw const FormatException('Invalid DEX table bounds');
      }
      return (count, offset);
    }

    final (stringCount, strings) = table(56, 4);
    final (typeCount, types) = table(64, 4);
    final (methodCount, methods) = table(88, 8);
    final (classCount, classes) = table(96, 32);

    final stringCache = <int, String?>{};
    String? identifier(int i) {
      if (i >= stringCount) throw const FormatException('Invalid string index');
      if (stringCache.containsKey(i)) return stringCache[i];
      var p = u32(strings + 4 * i);
      if (p < 112 || p >= bytes.length) {
        throw const FormatException('Invalid DEX string offset');
      }
      // MUTF-8 length prefix; ASCII-only identifiers are supported.
      var terminated = false;
      for (var j = 0; j < 5 && p < bytes.length; j++) {
        if ((bytes[p++] & 0x80) == 0) { terminated = true; break; }
      }
      if (!terminated) throw const FormatException('Invalid DEX string length');
      final start = p;
      while (p < bytes.length && p - start <= 256 && bytes[p] != 0) {
        if (bytes[p] < 32 || bytes[p] > 126) return null;
        p++;
      }
      if (p >= bytes.length || p - start > 256) return null;
      final value = String.fromCharCodes(bytes.sublist(start,p));
      // Cache only identifier-shaped strings, not arbitrary data.
      final safe = _descriptor.hasMatch(value) || _method.hasMatch(value) ? value : null;
      if (stringCache.length < 4096) stringCache[i] = safe;
      return safe;
    }

    String? className(int i) {
      if (i >= typeCount) throw const FormatException('Invalid type index');
      final id = identifier(u32(types + i * 4));
      return id != null && _descriptor.hasMatch(id) ? id : null;
    }

    final definitions = <String>{};
    final refs = <String,List<String>>{};
    final api = <String,int>{};
    for (var i = 0; i < classCount && i < 20000 && definitions.length < maxClasses; i++) {
      final name = className(u32(classes + i * 32));
      if (name != null) definitions.add(name);
    }

    String? category(String name) {
      if (name.startsWith('Ljavax/crypto/') || name.startsWith('Ljava/security/')) return 'Crypto';
      if (name.startsWith('Ljava/net/') || name.startsWith('Lokhttp3/') ||
          name.startsWith('Ljavax/net/')) return 'Network';
      if (name.startsWith('Landroid/webkit/')) return 'WebView';
      if (name.startsWith('Landroid/database/') || name.startsWith('Landroid/content/SharedPreferences')) return 'Storage';
      if (name.startsWith('Landroid/location/')) return 'Location';
      return null;
    }

    var retained = 0;
    final count = methodCount > 100000 ? 100000 : methodCount;
    for (var i = 0; i < count; i++) {
      final offset = methods + i * 8;
      final owner = className(u16(offset));
      if (owner == null) continue;
      final kind = category(owner);
      if (kind != null) api.update(kind,(n)=>n+1,ifAbsent:()=>1);
      if (!definitions.contains(owner) || retained >= maxMethods) continue;
      final name = identifier(u32(offset + 4));
      if (name != null && _method.hasMatch(name)) {
        final items = refs.putIfAbsent(owner,()=>[]);
        if (!items.contains(name)) { items.add(name); retained++; }
      }
    }
    return DexStructure(definitions.toList()..sort(),refs,api,
      classCount > maxClasses || methodCount > count || retained >= maxMethods);
  }
}
