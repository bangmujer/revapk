import 'package:flutter_test/flutter_test.dart';

import 'package:revapk/src/app/app.dart';

void main() {
  testWidgets('RevAPK smoke test — home tabs render', (tester) async {
    await tester.pumpWidget(const RevApkApp());
    await tester.pumpAndSettle();

    expect(find.text('Proyek'), findsWidgets);
    expect(find.text('Patch'), findsOneWidget);
    expect(find.text('Rebuild'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Pilih file APK'), findsOneWidget);
  });
}
