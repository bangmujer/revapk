/// Additional local-only read-only analysis: DEX symbols, ELF and redacted indicators.
library;

import 'dart:convert';
import 'dart:typed_data';
import 'apk_archive.dart';
import 'dex_structure.dart';

/// Result intentionally contains counts, not secret values or raw source.
class ExtendedAudit {
  const ExtendedAudit({this.dex = const {}, this.elf = const {},
    this.secretIndicators = const {}, this.warnings = const []});
  final Map<String,DexStructure> dex;
  final Map<String,Map<String,Object>> elf;
  final Map<String,Map<String,int>> secretIndicators;
  final List<String> warnings;
  Map<String,Object> toJson()=> {
    'dexStructure':dex.map((key,value)=>MapEntry(key,value.toJson())),
    'elfHeaders':elf,'redactedCredentialIndicatorCounts':secretIndicators,
    'warnings':warnings,
  };
}

/// Lightweight leak indicators are only counts; no value is returned.
class ExtendedAuditReader {
  static const _entryLimit = 8 * 1024 * 1024;
  static const _totalLimit = 32 * 1024 * 1024;
  static const _textLimit = 1024 * 1024;
  static final _patterns = <String,RegExp>{
    'Private key marker': RegExp(r'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),
    'Credential assignment marker': RegExp(
      r'''(?:api[_-]?key|client[_-]?secret|password|access[_-]?token)\s*[:=]\s*["'][^"'\r\n]{12,256}["']''',
      caseSensitive:false),
  };

  /// Count potential leaks without retaining matched substrings.
  static Map<String,int> redactedIndicators(String text) => {
    for (final e in _patterns.entries)
      if (e.value.hasMatch(text)) e.key: e.value.allMatches(text).take(1000).length,
  };

  /// Bounded archive analysis performed without extracting to a directory.
  static ExtendedAudit read(ApkArchive archive) {
    final dex=<String,DexStructure>{}, elf=<String,Map<String,Object>>{},
        secrets=<String,Map<String,int>>{};
    final warnings=<String>[];
    var total=0, examined=0, skipped=0;
    for(final entry in archive.entries) {
      final name=entry.name;
      final isDex=RegExp(r'^classes(?:[0-9]+)?\.dex$').hasMatch(name);
      final isElf=RegExp(r'^lib/[^/]+/[^/]+\.so$').hasMatch(name);
      final isText=RegExp(r'\.(js|json|xml|properties|txt|cfg|ini)$',caseSensitive:false)
          .hasMatch(name) && name!='AndroidManifest.xml';
      if(entry.isDirectory||(!isDex&&!isElf&&!isText)) continue;
      final limit=isText?_textLimit:_entryLimit;
      if(entry.size>limit||total+entry.size>_totalLimit||examined>=500) {
        skipped++;continue;
      }
      try {
        examined++;total+=entry.size;
        final bytes=archive.read(entry,limit:limit);
        if(isDex) {
          try { dex[name]=DexStructureReader.read(bytes); }
          on FormatException { warnings.add('$name: tabel simbol DEX tidak didukung atau tidak valid.'); }
        }
        if(isElf) {
          final info=elfHeader(bytes);
          if(info!=null) elf[name]=info;
          else warnings.add('$name: bukan header ELF yang didukung.');
        }
        if(isText||isDex) {
          final indicators=redactedIndicators(latin1.decode(bytes));
          if(indicators.isNotEmpty) secrets[name]=indicators;
        }
      } on FormatException {
        warnings.add('$name: pembacaan analisis tambahan gagal.');
      }
    }
    if(skipped>0) warnings.add('$skipped entri tambahan dilewati karena batas ukuran/jumlah.');
    return ExtendedAudit(dex:dex,elf:elf,secretIndicators:secrets,warnings:warnings);
  }

  /// Identify ELF class, endian and machine only; not native decompilation.
  static Map<String,Object>? elfHeader(Uint8List bytes) {
    if(bytes.length<52||bytes[0]!=0x7f||bytes[1]!=69||bytes[2]!=76||bytes[3]!=70||
       (bytes[4]!=1&&bytes[4]!=2)||(bytes[5]!=1&&bytes[5]!=2)||
       (bytes[4]==2&&bytes.length<64)) return null;
    final endian=bytes[5]==1?Endian.little:Endian.big;
    final d=ByteData.sublistView(bytes);
    final machine=d.getUint16(18,endian);
    const names={3:'x86',40:'ARM',62:'x86_64',183:'AArch64',243:'RISC-V'};
    return {'bits':bytes[4]==1?32:64,'endian':bytes[5]==1?'little':'big',
      'machine':names[machine]??'ID $machine','type':d.getUint16(16,endian)};
  }
}
