/// Home screen — the 5-tab shell: Proyek, Patch, Rebuild, Riwayat, Pengaturan.

library;

import 'package:flutter/material.dart';

import 'package:revapk/src/core/state/app_state.dart';
import 'package:revapk/src/features/history/history_tab.dart';
import 'package:revapk/src/features/patches/patch_tab.dart';
import 'package:revapk/src/features/apk_info/projects_tab.dart';
import 'package:revapk/src/features/rebuild/rebuild_tab.dart';
import 'package:revapk/src/features/settings/settings_tab.dart';

/// Home screen with the 5 main tabs.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      ProjectsTab(state: widget.state),
      PatchTab(state: widget.state),
      RebuildTab(state: widget.state),
      HistoryTab(state: widget.state),
      SettingsTab(state: widget.state),
    ];
    const titles = ['Proyek', 'Patch', 'Rebuild', 'Riwayat', 'Pengaturan'];
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titles[_index]),
            const Text(
              'RevAPK v0.1.0 — decompile / recompile APK',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) => pages[_index],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF161B22),
        selectedItemColor: const Color(0xFF2DD4BF),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.folder_open),
            label: 'Proyek',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.build),
            label: 'Patch',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.autorenew),
            label: 'Rebuild',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
