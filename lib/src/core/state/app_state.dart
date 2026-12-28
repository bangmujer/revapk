/// Shared app state — picked APK, staged scripts, rebuild, terminal log, history, settings.

library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'package:revapk/src/core/models/apk_info.dart';
import 'package:revapk/src/core/models/log_entry.dart';
import 'package:revapk/src/core/models/patch_script.dart';
import 'package:revapk/src/core/models/project_record.dart';
import 'package:revapk/src/core/utils/constants.dart';
import 'package:revapk/src/core/engine/apk_engine.dart';
import 'package:revapk/src/core/audit/project_files.dart';
import 'package:revapk/src/features/history/history_store.dart';
import 'package:revapk/src/features/settings/settings_store.dart';
import 'package:revapk/src/features/terminal/log_store.dart';

/// Shared state for all tabs. Kept in one ChangeNotifier so the picked APK,
/// its structure, the staged scripts and the rebuild result stay in sync.
/// Terminal log lives in the [LogStore] mixin.
class AppState extends ChangeNotifier with LogStore {
  AppState() {
    _init();
  }

  // --- selected APK -------------------------------------------------------
  ApkInfo? apkInfo;
  List<ApkEntry> entries = [];
  bool analyzing = false;
  String? analyzeError;

  // --- patch scripts (staged in v0.1.0) ------------------------------------
  List<PatchScript> scripts =
      PatchScript.catalogue.map((s) => s.copyWith()).toList();

  List<PatchScript> get enabledScripts =>
      scripts.where((s) => s.enabled).toList();

  void toggleScript(String id, bool value) {
    scripts = scripts
        .map((s) => s.id == id ? s.copyWith(enabled: value) : s)
        .toList();
    final script = scripts.firstWhere((s) => s.id == id);
    addLog(
      'PATCH',
      '${script.name} ... ${value ? 'ON (staged)' : 'OFF'}',
      LogLevel.info,
    );
    notifyListeners();
  }

  // --- rebuild -------------------------------------------------------------
  String? extractedDir;
  String? outputPath;
  String rebuildStatus = 'Belum ada rebuild.';
  bool rebuilding = false;

  // --- history / settings ---------------------------------------------------
  List<ProjectRecord> history = [];
  ProcessMode mode = ProcessMode.onDevice;
  String serverUrl = SettingsStore.defaultServerUrl;

  Future<void> _init() async {
    history = await HistoryStore.load();
    mode = await SettingsStore.loadMode();
    serverUrl = await SettingsStore.loadServerUrl();
    notifyListeners();
  }

  Future<void> setMode(ProcessMode value) async {
    mode = value;
    await SettingsStore.saveMode(value);
    notifyListeners();
  }

  Future<void> setServerUrl(String value) async {
    serverUrl = value.trim().isEmpty ? SettingsStore.defaultServerUrl : value;
    await SettingsStore.saveServerUrl(serverUrl);
    notifyListeners();
  }

  /// Pick an APK file and load its info + structure.
  Future<String?> pickApk() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['apk'],
    );
    if (files.isEmpty) return null;
    final path = files.single.path;
    if (path == null) return 'File yang dipilih tidak punya path.';
    await loadApk(path);
    return null;
  }

  Future<void> loadApk(String path) async {
    if (analyzing || rebuilding) return;
    analyzing = true;
    apkInfo = null;
    analyzeError = null;
    entries = [];
    extractedDir = null;
    outputPath = null;
    rebuildStatus = 'Belum ada rebuild.';
    logs.clear();
    addLog('PROYEK', 'Memilih APK: $path');
    notifyListeners();
    try {
      final selected = await ApkEngine.getApkInfo(path);
      entries = await ApkEngine.listZipEntries(path);
      apkInfo = selected;
      final info = apkInfo;
      if (info != null) {
        addLog(
          'ANALISA',
          '${info.fileName} (${ApkEngine.formatSize(info.size)}) ... OK (${entries.length} entri)',
          LogLevel.success,
        );
        if (!hasManifest) {
          addLog(
            'ANALISA',
            'AndroidManifest.xml tidak ditemukan',
            LogLevel.warn,
          );
        }
      }
    } catch (e) {
      analyzeError = 'Gagal membaca APK: $e';
      addLog('ANALISA', 'Gagal membaca APK: $e', LogLevel.error);
    } finally {
      analyzing = false;
      notifyListeners();
    }
  }

  bool get hasManifest =>
      entries.any((e) => e.name == 'AndroidManifest.xml');

  bool get hasDex => entries.any((e) => e.name.endsWith('.dex'));

  Map<String, int> get folderSummary {
    final map = <String, int>{};
    for (final e in entries) {
      map.update(e.topFolder, (v) => v + 1, ifAbsent: () => 1);
    }
    return map;
  }

  /// v0.1.0 rebuild: unzip to cache, then re-zip to the output folder.
  /// This proves the round-trip works. Full signing (apksig) is v0.2.0 —
  /// the output of v0.1.0 is an unsigned re-zipped APK and is labelled so.
  Future<void> rebuild() async {
    if (analyzing || rebuilding) return;
    final info = apkInfo;
    if (info == null) {
      rebuildStatus = 'Pilih APK dulu di tab Proyek.';
      addLog('REBUILD', 'Tidak ada APK yang dipilih', LogLevel.error);
      notifyListeners();
      return;
    }
    if (mode == ProcessMode.vps) {
      rebuildStatus =
          'Worker VPS hanya mendukung audit statis saat ini. Gunakan companion desktop untuk rebuild dan signing.';
      addLog('REBUILD', 'Rebuild VPS belum tersedia', LogLevel.warn);
      notifyListeners();
      return;
    }
    if (!ApkEngine.hasNativeEngine) {
      rebuildStatus =
          'Rebuild ZIP on-device hanya bisa di Android. Di iPhone audit lokal/VPS tersedia; rebuild penuh memakai companion desktop.';
      addLog(
        'REBUILD',
        'Rebuild on-device hanya bisa di Android',
        LogLevel.warn,
      );
      notifyListeners();
      return;
    }
    rebuilding = true;
    rebuildStatus = 'Mengekstrak APK…';
    addLog('REBUILD', '${info.fileName} ... mulai');
    addLog(
      'PATCH',
      '${enabledScripts.length} script staged (belum dieksekusi di v0.1.0)',
      LogLevel.warn,
    );
    notifyListeners();
    try {
      final backup = await ProjectFiles.backup(info.path, info.sha256);
      addLog('BACKUP', 'Hash backup terverifikasi', LogLevel.success);
      final dir = await ApkEngine.unzipToCache(backup);
      if (dir == null) {
        rebuildStatus = 'Gagal mengekstrak APK (engine native tidak merespons).';
        addLog('REBUILD', 'Gagal mengekstrak APK', LogLevel.error);
        rebuilding = false;
        notifyListeners();
        return;
      }
      extractedDir = dir;
      addLog('DECOMPILE', 'unzip -> cache ... OK', LogLevel.success);
      rebuildStatus = 'Menyusun ulang APK (re-zip)…';
      notifyListeners();

      final docs = await getApplicationDocumentsDirectory();
      final outDir = Directory('${docs.path}/${AppConstants.outputFolder}');
      await outDir.create(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final outPath =
          '${outDir.path}/${info.fileName.replaceAll(RegExp(r'\.apk$', caseSensitive: false), '')}-revapk-$stamp.apk';
      final result = await ApkEngine.rezipApk(dir, outPath);
      if (result == null) {
        rebuildStatus = 'Gagal re-zip APK.';
        addLog('REBUILD', 'Gagal re-zip APK', LogLevel.error);
        rebuilding = false;
        notifyListeners();
        return;
      }
      outputPath = result;
      final size = await File(result).length();
      rebuildStatus =
          'Re-zip selesai (${ApkEngine.formatSize(size)}). BELUM DI-SIGN — signing penuh (apksig) di v0.2.0, jadi APK ini belum bisa di-install langsung.';
      addLog(
        'REBUILD',
        're-zip ... SUCCESS (${ApkEngine.formatSize(size)})',
        LogLevel.success,
      );
      addLog(
        'REBUILD',
        'BELUM DI-SIGN — signing apksig di v0.2.0',
        LogLevel.warn,
      );
      await _recordHistory('re-zip selesai (belum di-sign)');
    } catch (e) {
      rebuildStatus = 'Rebuild gagal: $e';
      addLog('REBUILD', 'Rebuild gagal: $e', LogLevel.error);
    } finally {
      rebuilding = false;
      notifyListeners();
    }
  }

  Future<void> _recordHistory(String status) async {
    final info = apkInfo;
    if (info == null) return;
    final record = ProjectRecord(
      apkName: info.fileName,
      apkPath: info.path,
      apkSize: info.size,
      sha256: info.sha256,
      dateIso: DateTime.now().toIso8601String(),
      scriptIds: enabledScripts.map((s) => s.id).toList(),
      status: status,
      outputPath: outputPath,
    );
    await HistoryStore.add(record);
    history = await HistoryStore.load();
  }

  Future<void> saveCurrentAsStaged() async {
    final info = apkInfo;
    if (info == null) return;
    addLog(
      'PATCH',
      'Pilihan script disimpan ke riwayat (${enabledScripts.length} aktif)',
      LogLevel.success,
    );
    await _recordHistory('staged — script dipilih, belum dieksekusi');
  }

  Future<void> clearHistory() async {
    await HistoryStore.clear();
    history = [];
    notifyListeners();
  }
}
