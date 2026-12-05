import 'dart:convert';

/// Encoding detection + decoding helpers (feature 58, Auto-decode).
///
/// Pure functions — used by the string decoder, the Secret Finder (v0.6.0)
/// and the JS Multi-Layer Decoder (v0.6.0). No platform code here.
enum EncodingKind {
  plain,
  base64,
  base64Url,
  hex,
  urlEncoded,
  unicodeEscape,
  jwt,
  rot13,
}

/// Detects the most likely encoding of [value].
///
/// Returns [EncodingKind.plain] when nothing matches.
EncodingKind detectEncoding(String value) {
  final v = value.trim();
  if (v.isEmpty) return EncodingKind.plain;
  // JWT: three base64url segments.
  if (RegExp(r'^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$')
      .hasMatch(v)) {
    return EncodingKind.jwt;
  }
  // Hex: even length, only hex chars, at least 4 chars.
  if (v.length >= 4 &&
      v.length.isEven &&
      RegExp(r'^[0-9a-fA-F]+$').hasMatch(v)) {
    return EncodingKind.hex;
  }
  // URL-encoded: contains %XX sequences.
  if (RegExp(r'%[0-9A-Fa-f]{2}').hasMatch(v)) return EncodingKind.urlEncoded;
  // Unicode escapes: \uXXXX.
  if (v.contains(r'\u')) return EncodingKind.unicodeEscape;
  // Base64 / Base64URL: length multiple of 4 (with padding) or decodable.
  final b64 = RegExp(r'^[A-Za-z0-9+/=_-]+$').hasMatch(v) && v.length >= 8;
  if (b64) {
    if (v.contains('-') || v.contains('_')) return EncodingKind.base64Url;
    return EncodingKind.base64;
  }
  return EncodingKind.plain;
}

/// Decodes a Base64 string to UTF-8 text, or returns null when invalid.
String? decodeBase64(String value) {
  try {
    final normalized = value.replaceAll('-', '+').replaceAll('_', '/');
    final padded = normalized.padRight(
      normalized.length + (4 - normalized.length % 4) % 4,
      '=',
    );
    return utf8.decode(base64.decode(padded));
  } catch (_) {
    return null;
  }
}

/// Decodes a hex string to UTF-8 text, or returns null when invalid.
String? decodeHex(String value) {
  try {
    final bytes = <int>[];
    for (var i = 0; i + 1 < value.length; i += 2) {
      bytes.add(int.parse(value.substring(i, i + 2), radix: 16));
    }
    return utf8.decode(bytes);
  } catch (_) {
    return null;
  }
}

/// ROT13 — symmetric, so decode == encode.
String decodeRot13(String value) {
  return value.split('').map((c) {
    final code = c.codeUnitAt(0);
    if (code >= 65 && code <= 90) {
      return String.fromCharCode(65 + (code - 65 + 13) % 26);
    }
    if (code >= 97 && code <= 122) {
      return String.fromCharCode(97 + (code - 97 + 13) % 26);
    }
    return c;
  }).join();
}

/// Decodes one layer according to [kind]; returns null when not decodable.
String? decodeOneLayer(String value, EncodingKind kind) {
  switch (kind) {
    case EncodingKind.base64:
    case EncodingKind.base64Url:
      return decodeBase64(value);
    case EncodingKind.hex:
      return decodeHex(value);
    case EncodingKind.urlEncoded:
      try {
        return Uri.decodeFull(value);
      } catch (_) {
        return null;
      }
    case EncodingKind.unicodeEscape:
      try {
        return jsonDecode('"$value"') as String;
      } catch (_) {
        return null;
      }
    case EncodingKind.rot13:
      return decodeRot13(value);
    case EncodingKind.jwt:
    case EncodingKind.plain:
      return null;
  }
}

/// Decodes [value] layer by layer until no further encoding is detected.
/// Returns the chain: original + each decoded layer.
List<String> decodeChain(String value, {int maxLayers = 5}) {
  final chain = <String>[value];
  var current = value;
  for (var i = 0; i < maxLayers; i++) {
    final kind = detectEncoding(current);
    if (kind == EncodingKind.plain) break;
    final decoded = decodeOneLayer(current, kind);
    if (decoded == null || decoded == current) break;
    chain.add(decoded);
    current = decoded;
  }
  return chain;
}
