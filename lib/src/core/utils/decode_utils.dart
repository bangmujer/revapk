import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Encoding detection + decoding helpers (feature 58, Auto-decode).
///
/// Pure functions — used by the string decoder, the Secret Finder (v0.6.0)
/// and the JS Multi-Layer Decoder (v0.6.0). No platform code here.
enum EncodingKind {
  plain,
  base64,
  base64Url,
  base32,
  htmlEntity,
  quotedPrintable,
  gzipBase64,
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
  if (v.isEmpty || v.length > 65536) return EncodingKind.plain;
  if (v.startsWith('H4sI') && RegExp(r'^[A-Za-z0-9+/=]+$').hasMatch(v)) return EncodingKind.gzipBase64;
  if (RegExp(r'&(?:amp|lt|gt|quot|apos|#[0-9]+|#x[0-9a-fA-F]+);').hasMatch(v)) return EncodingKind.htmlEntity;
  if (RegExp(r'=[0-9A-Fa-f]{2}').hasMatch(v) && !v.endsWith('=')) return EncodingKind.quotedPrintable;
  if (RegExp(r'^[A-Z2-7]+={1,6}$').hasMatch(v) && v.length % 8 == 0) return EncodingKind.base32;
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
  if(value.length>65536) return null;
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
  if(value.length>65536 || value.length.isOdd || !RegExp(r'^[0-9a-fA-F]*$').hasMatch(value)) return null;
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
    case EncodingKind.base32:
      return decodeBase32(value);
    case EncodingKind.htmlEntity:
      return decodeEntities(value);
    case EncodingKind.quotedPrintable:
      return decodeQuotedPrintable(value);
    case EncodingKind.gzipBase64:
      return decodeGzipBase64(value);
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
      return decodeJwt(value);
    case EncodingKind.plain:
      return null;
  }
}

/// Decodes [value] layer by layer until no further encoding is detected.
/// Returns the chain: original + each decoded layer.
List<String> decodeChain(String value, {int maxLayers = 5}) {
  if(value.length > 65536) return [value];
  final chain = <String>[value];
  var current = value;
  for (var i = 0; i < maxLayers.clamp(0,8); i++) {
    final kind = detectEncoding(current);
    if (kind == EncodingKind.plain) break;
    final decoded = decodeOneLayer(current, kind);
    if (decoded == null || chain.contains(decoded)) break;
    chain.add(decoded);
    current = decoded;
  }
  return chain;
}

/// Decode RFC 4648 Base32 into UTF-8, with canonical zero padding bits.
String? decodeBase32(String value) {
  if(value.length>65536 || !RegExp(r'^[A-Z2-7]+={0,6}$').hasMatch(value)) return null;
  const alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  final clean=value.replaceFirst(RegExp(r'=+$'),'');
  if(![0,2,4,5,7].contains(clean.length%8)) return null;
  if(value.contains('=') && value.length%8!=0) return null;
  var bits=0, buffer=0;
  final output=<int>[];
  for(final code in clean.split('')) {
    buffer=(buffer<<5)|alphabet.indexOf(code);bits+=5;
    if(bits>=8) {bits-=8;output.add((buffer>>bits)&255);buffer&=(1<<bits)-1;}
  }
  if(buffer!=0) return null;
  try {return utf8.decode(output);} catch(_) {return null;}
}

/// Decode named and numeric HTML entities, never execute HTML.
String? decodeEntities(String value) {
  if(value.length>65536) return null;
  const known={'amp':'&','lt':'<','gt':'>','quot':'"','apos':"'"};
  return value.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|amp|lt|gt|quot|apos);'),(m){
    final item=m[1]!;
    if(known.containsKey(item)) return known[item]!;
    final n=item.startsWith('#x')?int.tryParse(item.substring(2),radix:16):int.tryParse(item.substring(1));
    if(n==null||n<0||n>0x10ffff||(n>=0xd800&&n<=0xdfff)) return m[0]!;
    return String.fromCharCode(n);
  });
}

/// Decode quoted printable including soft line breaks.
String? decodeQuotedPrintable(String value) {
  if(value.length>65536) return null;
  final source=value.replaceAll(RegExp(r'=\r?\n'),'');
  final bytes=<int>[];
  for(var i=0;i<source.length;i++) {
    if(source[i]=='=' && i+2<source.length) {
      final n=int.tryParse(source.substring(i+1,i+3),radix:16);
      if(n==null) return null;
      bytes.add(n);i+=2;
    } else {
      if(source.codeUnitAt(i)>127) return null;
      bytes.add(source.codeUnitAt(i));
    }
  }
  try {return utf8.decode(bytes);} catch(_) {return null;}
}

/// Decode gzip wrapped in Base64, refusing inflation beyond 64 KiB.
String? decodeGzipBase64(String value) {
  if(value.length>65536) return null;
  try {
    final input=base64.decode(value);
    final sink=_LimitedOutput();
    final decoder=GZipCodec().decoder.startChunkedConversion(sink);
    for(var i=0;i<input.length;i+=512) {
      decoder.add(input.sublist(i,i+512>input.length?input.length:i+512));
    }
    decoder.close();
    return utf8.decode(sink.output.takeBytes());
  } catch(_) {return null;}
}
class _LimitedOutput implements Sink<List<int>> {
  final output=BytesBuilder();
  @override
  void add(List<int> data) {
    if(output.length+data.length>65536) throw const FormatException('Decoded output too large');
    output.add(data);
  }
  @override
  void close() {}
}

/// Display user-supplied JWT header/payload locally, without verifying signature.
String? decodeJwt(String value) {
  if(value.length>65536) return null;
  try {
    final pieces=value.split('.');
    if(pieces.length!=3) return null;
    final header=decodeBase64(pieces[0]),payload=decodeBase64(pieces[1]);
    if(header==null||payload==null) return null;
    return const JsonEncoder.withIndent('  ').convert({
      'signatureVerified':false,'header':jsonDecode(header),'payload':jsonDecode(payload),
    });
  } catch(_) {return null;}
}
