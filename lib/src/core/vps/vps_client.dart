/// Opt-in HTTPS client for the authenticated RevAPK audit worker.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// The raw APK is sent only by an explicit upload call, never on file pick.
class VpsClient {
  VpsClient(String baseUrl, this._token) : _base = validateBaseUrl(baseUrl) {
    if (!RegExp(r'^[A-Za-z0-9._~-]{32,256}$').hasMatch(_token)) {
      throw const FormatException('Token worker harus 32–256 karakter.');
    }
    _http.connectionTimeout = const Duration(seconds: 10);
  }
  final Uri _base;
  final String _token;
  final _http = HttpClient();
  static const maxUpload = 64 * 1024 * 1024;
  static const maxResponse = 4 * 1024 * 1024;
  static const _timeout = Duration(seconds: 120);

  /// HTTPS only; no query, credentials, fragments or redirection.
  static Uri validateBaseUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty ||
        uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) {
      throw const FormatException('URL worker harus HTTPS tanpa query atau kredensial.');
    }
    return uri;
  }

  Uri _endpoint(String path) => _base.replace(
    path: '${_base.path.replaceFirst(RegExp(r'/+$'), '')}/v1/$path',
  );

  /// Verify worker capabilities without uploading anything.
  Future<Map<String, dynamic>> health() => _request('GET', 'health');

  /// Stream the selected APK in one bounded request (single-owner worker).
  Future<Map<String, dynamic>> upload(String path) async {
    final file = File(path);
    final size = await file.length();
    if (size < 22 || size > maxUpload) {
      throw const FormatException('Ukuran maksimum upload 64 MiB.');
    }
    return _request('POST', 'jobs', file: file, length: size);
  }

  String _validateId(String id) {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) {
      throw const FormatException('Job ID tidak valid.');
    }
    return id;
  }

  /// Poll a single job.
  Future<Map<String, dynamic>> status(String id) =>
      _request('GET', 'jobs/${_validateId(id)}');

  static const explanationTopics = {
    'overview': 'Ringkasan',
    'compatibility': 'Kompatibilitas',
    'structure': 'Struktur APK',
    'configuration': 'Konfigurasi defensif',
    'validation': 'Rencana validasi',
  };

  /// Optional model explanation on one fixed topic (not arbitrary prompts).
  Future<Map<String, dynamic>> explain(String id, {String topic = 'overview'}) {
    if (!explanationTopics.containsKey(topic)) {
      throw const FormatException('Topik AI tidak didukung.');
    }
    final suffix = topic == 'overview' ? '' : '/$topic';
    return _request('POST', 'jobs/${_validateId(id)}/explain$suffix');
  }

  /// Explicitly remove a completed or queued report on the server.
  Future<Map<String, dynamic>> remove(String id) =>
      _request('DELETE', 'jobs/${_validateId(id)}');

  String _reviewPath(String hash) {
    if(!RegExp(r'^[a-f0-9]{64}$').hasMatch(hash))throw const FormatException('Hash APK tidak valid.');
    return 'reviews/$hash';
  }

  Future<Map<String,dynamic>> reviewNotes(String hash)=>_request('GET',_reviewPath(hash));
  Future<Map<String,dynamic>> addReviewNote(String hash,String author,String text)=>
    _request('POST',_reviewPath(hash),jsonBody:{'author':author,'text':text});

  Future<Map<String, dynamic>> _request(String method, String path,
      {File? file, int length = 0, Map<String,String>? jsonBody}) async {
    final request = await _http.openUrl(method, _endpoint(path)).timeout(_timeout);
    request.followRedirects = false;
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (file != null) {
      request.headers.set(HttpHeaders.contentTypeHeader,
          'application/vnd.android.package-archive');
      request.contentLength = length;
      await request.addStream(file.openRead()).timeout(_timeout);
    } else if(jsonBody!=null) {
      final data=utf8.encode(jsonEncode(jsonBody));
      request.headers.set(HttpHeaders.contentTypeHeader,'application/json');
      request.contentLength=data.length;
      request.add(data);
    } else if (method == 'POST') {
      request.contentLength = 0;
    }
    final response = await request.close().timeout(_timeout);
    final bytes = BytesBuilder();
    await for (final chunk in response.timeout(_timeout)) {
      if (bytes.length + chunk.length > maxResponse) {
        throw const FormatException('Response worker terlalu besar.');
      }
      bytes.add(chunk);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Worker HTTP ${response.statusCode}');
    }
    final value = jsonDecode(utf8.decode(bytes.takeBytes()));
    if (value is! Map<String, dynamic>) throw const FormatException('Response JSON tidak valid.');
    return value;
  }

  /// Dispose active requests when leaving the screen.
  void close() => _http.close(force: true);
}
