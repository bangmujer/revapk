import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/utils/decoder_export.dart';

void main() {
  test('CSV quotes values and guards formula-prefixed content', () {
    final chain = ['YWJj', '=SUM(1,2)', 'line "quoted"\nsecond'];
    final csv = DecoderExport.csv(chain);
    expect(csv, contains('"\'=SUM(1,2)"'));
    expect(csv, contains('"line ""quoted""\nsecond"'));
    expect(DecoderExport.text(chain), contains('=SUM(1,2)'));
    expect(() => DecoderExport.csv(['one']), throwsFormatException);
  });
}
