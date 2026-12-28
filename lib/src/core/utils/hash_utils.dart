import 'dart:io';
import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Hash helpers. Pure functions, no platform code.
class HashUtils {
  HashUtils._();

  /// Lower-case hex SHA-256 of a file's bytes.
  static Future<String> sha256OfFile(File file) async {
    return (await sha256.bind(file.openRead()).first).toString();
  }

  /// Lower-case hex SHA-256 of a UTF-8 string.
  static String sha256OfString(String value) =>
      sha256.convert(utf8.encode(value)).toString();
}
