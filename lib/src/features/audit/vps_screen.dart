/// Explicitly consented VPS audit and optional aggregate AI explanation.
library;

import 'dart:convert';
import 'package:flutter/material.dart';
import '../../core/vps/vps_client.dart';

/// The token is session-only. Never saved into shared preferences or history.
class VpsScreen extends StatefulWidget {
  const VpsScreen({super.key, required this.path, required this.serverUrl});
  final String path, serverUrl;

  @override
  State<VpsScreen> createState() => _VpsScreenState();
}

class _VpsScreenState extends State<VpsScreen> {
  late final TextEditingController _url;
  final _token = TextEditingController();
  VpsClient? _client;
  bool _busy = false;
  String? _id, _status, _error;
  String _topic = 'overview';
  List<String> _topics = const ['overview'];
  final Map<String, String> _explanations = {};
  Map<String, dynamic>? _report;
  bool _aiAvailable = false;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: widget.serverUrl);
  }

  @override
  void dispose() {
    _client?.close();
    _token.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<bool> _confirm(String title, String detail) async =>
      await showDialog<bool>(context: context, builder: (context) => AlertDialog(
        title: Text(title), content: Text(detail), actions: [
          TextButton(onPressed: () => Navigator.pop(context,false),child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context,true),child: const Text('Izinkan')),
        ],
      )) ?? false;

  Future<void> _perform(Future<void> Function() task) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      await task();
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload() async {
    if (!await _confirm('Upload APK?',
        'File APK akan dikirim ke server yang dipilih: ${_url.text}. Pastikan server milik sendiri atau dipercaya. Worker hanya melakukan audit statis.')) return;
    if (!mounted) return;
    await _perform(() async {
      _client?.close();
      _client = VpsClient(_url.text,_token.text.trim());
      final capabilities = await _client!.health();
      if (!mounted) return;
      setState(() {
        _aiAvailable = capabilities['explain'] == true;
        _status = 'Mengunggah…';
        _report = null;
        _explanations.clear();
        final offered = capabilities['explainTopics'];
        _topics = [for (final topic in VpsClient.explanationTopics.keys)
          if (topic == 'overview' || (offered is List && offered.contains(topic))) topic];
        _topic = 'overview';
        _id = null;
      });
      final job = await _client!.upload(widget.path);
      if (!mounted) return;
      final id = job['id'];
      if (id is! String) throw const FormatException('Job ID tidak ditemukan.');
      setState(() => _id = id);
      _applyJob(job);
      for (var i = 0; i < 60 && mounted &&
          (_status == 'queued' || _status == 'running' || _status == 'receiving'); i++) {
        await Future<void>.delayed(const Duration(seconds: 3));
        if (!mounted) return;
        final updated = await _client!.status(id);
        if (mounted) _applyJob(updated);
      }
    });
  }

  void _applyJob(Map<String,dynamic> job) {
    if (!mounted) return;
    setState(() {
      _status = job['status']?.toString();
      if (job['result'] is Map<String,dynamic>) {
        _report = job['result'] as Map<String,dynamic>;
      }
      if (_status == 'failed') _error = 'Audit worker gagal.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Audit VPS')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Server Node worker opsional. Audit statis saja; tidak menjalankan APK. Token hanya disimpan selama sesi ini.'),
      const SizedBox(height: 12),
      TextField(controller: _url, enabled: !_busy && _id == null,
        keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'URL HTTPS worker')),
      TextField(controller: _token, enabled: !_busy && _id == null, obscureText: true,
        autocorrect: false, enableSuggestions: false,
        decoration: const InputDecoration(labelText: 'Bearer token worker')),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _busy || _id != null ? null : _upload,
        icon: const Icon(Icons.cloud_upload_outlined), label: const Text('Upload untuk audit')),
      if (_busy) const LinearProgressIndicator(),
      if (_status != null) Text('Status: $_status'),
      if (_error != null) Text(_error!, style: const TextStyle(color: Colors.redAccent)),
      if (_status == 'complete' && _aiAvailable) ...[
        const SizedBox(height: 8),
        Text('AI Assistant', style: Theme.of(context).textTheme.titleLarge),
        DropdownButton<String>(
          value: _topic, isExpanded: true,
          items: _topics.map((topic) => DropdownMenuItem(value: topic, child: Text(VpsClient.explanationTopics[topic]!))).toList(),
          onChanged: _busy ? null : (topic) { if (topic != null) setState(() => _topic = topic); },
        ),
        const Text('Pilih topik. Hanya ringkasan agregat dikirim ke provider setelah konfirmasi.'),
      ],
      if (_id != null) Wrap(spacing: 8, children: [
        OutlinedButton(onPressed: _busy ? null : () => _perform(() async {
          final job = await _client!.status(_id!);
          if (mounted) _applyJob(job);
        }), child: const Text('Refresh')),
        if (_status == 'complete' && _aiAvailable)
          OutlinedButton(onPressed: _busy ? null : () async {
            final topic = _topic;
            if (!await _confirm('Minta penjelasan AI: ${VpsClient.explanationTopics[topic]}?',
              'Hanya jumlah temuan, flag, SDK, jenis framework dan skor agregat dikirim ke provider yang dikonfigurasi operator. File, kode, nilai secret dan nama package tidak dikirim.')) return;
            if (!mounted) return;
            await _perform(() async {
              final result = await _client!.explain(_id!, topic: topic);
              if (mounted) setState(() => _explanations[topic] = result['explanation']?.toString() ?? 'Tidak ada hasil.');
            });
          }, child: const Text('Jelaskan dengan AI')),
        OutlinedButton(onPressed: _busy || _status == 'running' ? null : () => _perform(() async {
          await _client!.remove(_id!);
          if (mounted) setState(() {
            _id = null; _status = 'Dihapus'; _report = null; _explanations.clear();
          });
        }), child: const Text('Hapus job server')),
      ]),
      if (_explanations.isNotEmpty) ...[
        const SizedBox(height: 16), const Text('Riwayat sesi AI — bukan verifikasi runtime'),
        for (final explanation in _explanations.entries)
          Card(child: ExpansionTile(title: Text(VpsClient.explanationTopics[explanation.key]!),
            initiallyExpanded: explanation.key == _topic,
            children: [Padding(padding: const EdgeInsets.all(12), child: SelectableText(explanation.value))])),
      ],
      if (_report != null) ...[
        const SizedBox(height: 16), const Text('Laporan statis worker'),
        SelectableText(const JsonEncoder.withIndent('  ').convert(_report)),
      ],
    ]),
  );
}
