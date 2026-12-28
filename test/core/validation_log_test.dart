import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:revapk/src/core/audit/validation_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('manual validation results persist separately by APK hash', () async {
    SharedPreferences.setMockInitialValues({});
    final a = List.filled(64, 'a').join();
    final b = List.filled(64, 'b').join();
    expect((await ValidationLog.load(a)).outcomes, isEmpty);
    await ValidationLog.save(a, {'Packer': ValidationOutcome.passed, 'Native checks': ValidationOutcome.failed});
    final result = await ValidationLog.load(a);
    expect(result.outcomes['Packer'], ValidationOutcome.passed);
    expect(result.outcomes['Native checks'], ValidationOutcome.failed);
    expect(result.savedAt, isNotNull);
    expect((await ValidationLog.load(b)).outcomes, isEmpty);
    await expectLater(ValidationLog.load('invalid'), throwsFormatException);
  });
}
