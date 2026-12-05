import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:revapk/src/core/utils/decode_utils.dart';

void main() {
  group('detectEncoding', () {
    test('plain text stays plain', () {
      expect(detectEncoding('hello world'), EncodingKind.plain);
      expect(detectEncoding(''), EncodingKind.plain);
    });

    test('base64 is detected', () {
      expect(detectEncoding('aGVsbG8gd29ybGQ='), EncodingKind.base64);
    });

    test('hex is detected', () {
      expect(detectEncoding('68656c6c6f'), EncodingKind.hex);
    });

    test('url-encoded is detected', () {
      expect(detectEncoding('hello%20world'), EncodingKind.urlEncoded);
    });

    test('jwt is detected', () {
      expect(
        detectEncoding('eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.signature'),
        EncodingKind.jwt,
      );
    });
  });

  group('decode', () {
    test('base64 round-trips', () {
      expect(decodeBase64('aGVsbG8gd29ybGQ='), 'hello world');
      expect(decodeBase64('!!!not-base64!!!'), isNull);
    });

    test('hex round-trips', () {
      expect(decodeHex('68656c6c6f'), 'hello');
      expect(decodeHex('zz'), isNull);
    });

    test('rot13 is symmetric', () {
      expect(decodeRot13('uryyb'), 'hello');
      expect(decodeRot13(decodeRot13('secret')), 'secret');
    });

    test('decodeChain unwraps layers', () {
      // 'hello' -> base64 -> base64 again.
      const once = 'aGVsbG8=';
      final twice = base64.encode(utf8.encode(once));
      final chain = decodeChain(twice);
      expect(chain.last, 'hello');
      expect(chain.length, 3);
    });

    test('decodeChain stops on plain text', () {
      expect(decodeChain('already plain'), ['already plain']);
    });
  });
}
