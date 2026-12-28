/// Device-native OCR for explicitly selected local images. Never uploads data.
library;
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'asset_preview.dart';

class LocalOcr {
  static const _channel=MethodChannel('revapk/ocr');
  static const maxBytes=2*1024*1024;
  static bool get supported=>!kIsWeb&&(Platform.isAndroid||Platform.isIOS);
  static Future<String> recognize(Uint8List bytes) async {
    if(!supported)throw UnsupportedError('OCR native tersedia di Android/iOS.');
    if(bytes.isEmpty||bytes.length>maxBytes)throw const FormatException('Gambar maksimum 2 MiB.');
    final text=await _channel.invokeMethod<String>('recognize',{'bytes':bytes});
    if(text==null||text.length>65536)throw const FormatException('Hasil OCR tidak valid.');
    return AssetPreview.redact(text).$1;
  }
}
