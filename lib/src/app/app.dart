import 'package:flutter/material.dart';

import '../core/state/app_state.dart';
import 'app_theme.dart';
import 'home_screen.dart';

/// Root widget of RevAPK.
///
/// Owns the single [AppState] shared by all tabs.
class RevApkApp extends StatelessWidget {
  const RevApkApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState();
    return MaterialApp(
      title: 'RevAPK',
      theme: AppTheme.dark(),
      debugShowCheckedModeBanner: false,
      home: HomeScreen(state: state),
    );
  }
}
