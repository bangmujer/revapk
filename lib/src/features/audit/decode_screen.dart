/// Local text decoder: only user-entered text, no execution or network access.
library;

import 'package:flutter/material.dart';
import '../../core/utils/decode_utils.dart';

/// View bounded decoding chains for manually supplied encoded text.
class DecodeScreen extends StatefulWidget {
  const DecodeScreen({super.key});

  @override
  State<DecodeScreen> createState() => _DecodeScreenState();
}

class _DecodeScreenState extends State<DecodeScreen> {
  final _input = TextEditingController();
  List<String> _chain = const [];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Decoder teks')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Decode Base64, Hex, URL, Unicode, atau ROT13 secara lokal. Tidak mengeksekusi hasil decode.'),
      TextField(controller: _input, maxLength: 16384, maxLines: 5,
          decoration: const InputDecoration(labelText: 'Teks milik sendiri')),
      Wrap(spacing: 8, children: [
        FilledButton(onPressed: () => setState(() => _chain = decodeChain(_input.text)),
            child: const Text('Auto-decode')),
        OutlinedButton(onPressed: () => setState(() => _chain = [
          _input.text, decodeRot13(_input.text)]), child: const Text('ROT13')),
        TextButton(onPressed: () => setState(() { _input.clear(); _chain = []; }),
            child: const Text('Clear')),
      ]),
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
