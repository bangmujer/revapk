/// Local text decoder: only user-entered text, no execution or network access.
library;

import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../../core/utils/proto_inspector.dart';
import '../../core/utils/decode_utils.dart';
import '../../core/audit/project_files.dart';

/// View bounded decoding chains for manually supplied encoded text.
class DecodeScreen extends StatefulWidget {
  const DecodeScreen({super.key});

  @override
  State<DecodeScreen> createState() => _DecodeScreenState();
}

class _DecodeScreenState extends State<DecodeScreen> {
  final _input = TextEditingController();
  List<String> _chain = const [];
  String? _proto, _exportStatus;

  Future<void> _export() async {
    final chain = List<String>.of(_chain);
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Simpan hasil decode?'),
      content: const Text('CSV dan TXT akan berisi teks asli dan hasil decode. Jangan simpan token atau data sensitif yang tidak perlu. File hanya disimpan lokal.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    try {
      final path = await ProjectFiles.exportDecode(chain);
      if (mounted) setState(() => _exportStatus = 'Disimpan: $path');
    } catch (_) {
      if (mounted) setState(() => _exportStatus = 'Gagal menyimpan ekspor.');
    }
  }

  void _inspectProto() {
    setState(() {
      try {
        final hex = _input.text.replaceAll(RegExp(r'\s+'), '');
        if (hex.length.isOdd || !RegExp(r'^[0-9a-fA-F]+$').hasMatch(hex)) {
          throw const FormatException('Masukkan protobuf sebagai Hex.');
        }
        final bytes=Uint8List.fromList(List.generate(hex.length~/2,
          (i)=>int.parse(hex.substring(i*2,i*2+2),radix:16)));
        _proto=ProtoInspector.inspect(bytes).join('\n');
      } catch(e) { _proto='Gagal: $e'; }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Decoder teks')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Decode Base64/Base32, Hex, URL, Unicode, HTML, quoted-printable, gzip dan JWT secara lokal. JWT tidak diverifikasi; jangan membagikan token. Tidak mengeksekusi hasil decode.'),
      TextField(controller: _input, maxLength: 16384, maxLines: 5,
          decoration: const InputDecoration(labelText: 'Teks milik sendiri')),
      Wrap(spacing: 8, children: [
        FilledButton(onPressed: () => setState(() => _chain = decodeChain(_input.text)),
            child: const Text('Auto-decode')),
        OutlinedButton(onPressed: () => setState(() => _chain = [
          _input.text, decodeRot13(_input.text)]), child: const Text('ROT13')),
        OutlinedButton(onPressed: _inspectProto, child: const Text('Protobuf Hex')),
        TextButton(onPressed: () => setState(() { _input.clear(); _chain = []; _proto=null; }),
            child: const Text('Clear')),
      ]),
      if (_chain.length > 1)
        OutlinedButton.icon(onPressed: _export, icon: const Icon(Icons.save_alt),
          label: const Text('Ekspor CSV + TXT')),
      if (_exportStatus != null) SelectableText(_exportStatus!),
      if(_proto!=null) SelectableText(_proto!),
      if (_chain.length == 1) const Text('Tidak ada layer yang berhasil didecode.'),
      for (var i = 1; i < _chain.length; i++) Card(child: Padding(
        padding: const EdgeInsets.all(12), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text('Layer $i · ${detectEncoding(_chain[i - 1]).name}'),
            SelectableText(_chain[i])],
        ),
      )),
    ]),
  );
}
