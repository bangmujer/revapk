import 'package:flutter_test/flutter_test.dart';
import 'package:revapk/src/core/audit/crash_triage.dart';

void main(){
  test('local triage retains identifiers but not raw exception payload',(){
    final report=CrashTriage.analyze('''
12-25 12:00:00.000 E AndroidRuntime: FATAL EXCEPTION: main
12-25 12:00:00.001 E AndroidRuntime: java.lang.IllegalStateException: private-value
12-25 12:00:00.002 E AndroidRuntime:     at android.app.ActivityThread.main(ActivityThread.java:100)
12-25 12:00:00.003 E AndroidRuntime:     at com.example.owned.MainActivity.onCreate(MainActivity.kt:42)
Caused by: java.lang.NullPointerException: another-private-value
    at com.example.owned.Widget.render(Widget.kt:14)
''',packageHint:'com.example.owned');
    expect(report.causes,contains('java.lang.NullPointerException'));
    expect(report.appFrame?.line,42);
    expect(report.frames.length,3);
    expect(report.advice.any((item)=>item.contains('nullable')),isTrue);
    expect(report.advice.join(' '),isNot(contains('private-value')));
  });
}
