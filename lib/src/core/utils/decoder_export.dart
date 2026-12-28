/// Explicit local exports of user-supplied decoder results.
library;

import 'decode_utils.dart';

class DecoderExport {
  // Quote every field; neutralize spreadsheet formula interpretation.
  static String _cell(String value) {
    final unsafe = RegExp(r'^\s*[=+@-]|^[\t\r\n]').hasMatch(value);
    final safe = unsafe ? "'$value" : value;
    return '"${safe.replaceAll('"', '""')}"';
  }

  static String csv(List<String> chain) {
    if (chain.length < 2 || chain.length > 9 || chain.any((s) => s.length > 65536)) {
      throw const FormatException('Hasil decoder di luar batas ekspor.');
    }
    return [
      'layer,encoding,value',
      for (var i = 0; i < chain.length; i++)
        [i.toString(), detectEncoding(chain[i]).name, chain[i]].map(_cell).join(','),
    ].join('\r\n') + '\r\n';
  }

  static String text(List<String> chain) {
    // Run the same validation as CSV.
    csv(chain);
    return [
      for (var i = 0; i < chain.length; i++)
        'Layer $i · ${detectEncoding(chain[i]).name}\n${chain[i]}',
    ].join('\n\n');
  }
}
