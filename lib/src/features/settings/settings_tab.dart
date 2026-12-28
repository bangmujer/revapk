/// Tab Pengaturan — processing mode (on-device / VPS) + server URL + About.

library;

import 'package:flutter/material.dart';

import 'package:revapk/src/core/state/app_state.dart';
import 'package:revapk/src/features/settings/settings_store.dart';

/// Tab Pengaturan: processing mode + VPS server URL.
class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.state.serverUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (_urlController.text != state.serverUrl &&
        !_urlController.text.contains('mjr-dev')) {
      // Keep the field in sync if the stored value changes elsewhere.
      _urlController.text = state.serverUrl;
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mode pemrosesan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                RadioGroup<ProcessMode>(
                  groupValue: state.mode,
                  onChanged: (v) {
                    if (v != null) state.setMode(v);
                  },
                  child: const Column(
                    children: [
                      RadioListTile<ProcessMode>(
                        title: Text('Android on-device'),
                        subtitle: Text(
                          'Proses di HP Android langsung (default). Engine Kotlin native: unzip, list, re-zip.',
                        ),
                        value: ProcessMode.onDevice,
                      ),
                      RadioListTile<ProcessMode>(
                        title: Text('VPS (untuk iPhone)'),
                        subtitle: Text(
                          'Audit statis lewat worker VPS dengan izin upload dan token sesi.',
                        ),
                        value: ProcessMode.vps,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Server VPS',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Worker Node tersedia di source, tetapi harus di-deploy sendiri melalui HTTPS. Buka Proyek → Audit lewat VPS untuk memasukkan token sesi.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'URL server',
                    hintText: 'https://mjr-dev.my.id/revapk',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
                      await state.setServerUrl(_urlController.text);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('URL server disimpan.')),
                        );
                      }
                    },
                    child: const Text('Simpan URL server'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image(
                      image: AssetImage('assets/logo.png'),
                      width: 64,
                      height: 64,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tentang RevAPK',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'RevAPK v0.1.0 — toolkit decompile / recompile APK.\n\n'
                  'Batas jujur: full apktool Java TIDAK bisa jalan di HP. Mesin v0.1.0 adalah Flutter UI + engine Kotlin native (unzip, list entri, info package via PackageManager, re-zip). Audit preview membaca metadata AXML, SDK, permission dan lapisan proteksi. Editor AXML, eksekusi patch smali dan signing masih planned. Mode audit VPS membutuhkan worker yang telah di-deploy. Rebuild penuh dan signing menggunakan companion desktop terpisah.\n\n'
                  'Gunakan hanya untuk APK milik sendiri atau yang kamu punya izin untuk memodifikasinya.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
