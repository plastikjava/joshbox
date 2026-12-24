import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class UpdateInfo {
  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String changelog;

  const UpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    required this.changelog,
  });

  bool isNewerThan(int localVersionCode) => versionCode > localVersionCode;

  static UpdateInfo? fromJson(Map<String, dynamic> json) {
    final code = (json['versionCode'] as num?)?.toInt();
    final name = json['versionName'] as String?;
    final url = json['apkUrl'] as String?;
    if (code == null || code <= 0 || name == null || name.isEmpty || url == null || url.isEmpty) {
      return null;
    }
    return UpdateInfo(
      versionCode: code,
      versionName: name,
      apkUrl: url,
      changelog: (json['changelog'] as String?)?.trim() ?? 'Verbesserungen und neue Inhalte',
    );
  }
}

enum InstallLaunchResult {
  launched,
  needsPermission,
  error,
}

class UpdateService extends ChangeNotifier {
  static const _channel = MethodChannel('de.joshbox.joshbox/updater');
  static const String manifestUrl =
      'https://github.com/plastikjava/joshbox/releases/latest/download/version.json';

  int localVersionCode = 3;
  String localVersionName = '1.2.0';

  UpdateInfo? availableUpdate;
  bool checking = false;
  bool downloading = false;
  double downloadProgress = 0.0;
  String? lastError;
  String? _downloadedApkPath;
  int? _downloadedVersionCode;

  Future<void> init() async {
    try {
      final info = await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (info != null) {
        localVersionCode = (info['versionCode'] as num?)?.toInt() ?? localVersionCode;
        localVersionName = (info['versionName'] as String?) ?? localVersionName;
        notifyListeners();
      }
    } on MissingPluginException {
      // Safe fallback in unit tests or non-Android platforms
    } catch (_) {
      // Keep default version metadata
    }
    // Silent background check so offline startup is never delayed or disrupted
    unawaited(checkForUpdate(silent: true));
  }

  Future<UpdateInfo?> checkForUpdate({bool silent = true}) async {
    if (checking) return availableUpdate;
    checking = true;
    if (!silent) lastError = null;
    notifyListeners();

    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(Uri.parse(manifestUrl));
      req.headers.set('User-Agent', 'Joshbox/$localVersionName');
      req.followRedirects = true;
      req.maxRedirects = 6;
      final res = await req.close().timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) {
        if (!silent) {
          lastError = 'Update-Server nicht erreichbar (HTTP ${res.statusCode})';
        }
        return availableUpdate;
      }

      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        if (!silent) lastError = 'Ungültige Update-Antwort';
        return null;
      }

      final info = UpdateInfo.fromJson(decoded);
      if (info != null && info.isNewerThan(localVersionCode)) {
        availableUpdate = info;
      } else {
        availableUpdate = null;
      }
      lastError = null;
      return availableUpdate;
    } catch (_) {
      if (!silent) {
        lastError = 'Keine Internetverbindung';
      }
      return availableUpdate;
    } finally {
      client?.close();
      checking = false;
      notifyListeners();
    }
  }

  bool hasDownloadedFileFor(UpdateInfo info) {
    if (_downloadedApkPath == null || _downloadedVersionCode != info.versionCode) return false;
    final f = File(_downloadedApkPath!);
    return f.existsSync() && f.lengthSync() > 100000;
  }

  Future<InstallLaunchResult> downloadAndInstall(UpdateInfo info) async {
    if (downloading) return InstallLaunchResult.error;
    lastError = null;

    // Reuse already-downloaded APK if user just granted install permission
    if (hasDownloadedFileFor(info)) {
      return _launchInstaller(_downloadedApkPath!);
    }

    downloading = true;
    downloadProgress = 0.0;
    notifyListeners();

    HttpClient? client;
    try {
      final dirPath = await _channel.invokeMethod<String>('getUpdateDir');
      if (dirPath == null || dirPath.isEmpty) {
        lastError = 'Speicherordner nicht verfügbar';
        return InstallLaunchResult.error;
      }
      final file = File('$dirPath/joshbox-update.apk');
      if (file.existsSync()) {
        file.deleteSync();
      }

      client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final req = await client.getUrl(Uri.parse(info.apkUrl));
      req.headers.set('User-Agent', 'Joshbox/$localVersionName');
      req.followRedirects = true;
      req.maxRedirects = 8;
      final res = await req.close();

      if (res.statusCode != 200) {
        lastError = 'Download fehlgeschlagen (HTTP ${res.statusCode})';
        return InstallLaunchResult.error;
      }

      final totalBytes = res.contentLength;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in res) {
          sink.add(chunk);
          received += chunk.length;
          if (totalBytes > 0) {
            final p = (received / totalBytes).clamp(0.0, 1.0);
            if ((p - downloadProgress).abs() >= 0.01 || p >= 1.0) {
              downloadProgress = p;
              notifyListeners();
            }
          }
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      if (!file.existsSync() || file.lengthSync() < 100000) {
        lastError = 'Heruntergeladene Datei ist unvollständig';
        return InstallLaunchResult.error;
      }

      _downloadedApkPath = file.path;
      _downloadedVersionCode = info.versionCode;
      downloadProgress = 1.0;
      downloading = false;
      notifyListeners();

      return await _launchInstaller(file.path);
    } catch (_) {
      lastError = 'Download abgebrochen. Prüfe die WLAN-Verbindung.';
      return InstallLaunchResult.error;
    } finally {
      client?.close();
      if (downloading) {
        downloading = false;
        notifyListeners();
      }
    }
  }

  Future<InstallLaunchResult> _launchInstaller(String path) async {
    try {
      final res = await _channel.invokeMethod<String>('installApk', {'path': path});
      if (res == 'NEEDS_PERMISSION') {
        return InstallLaunchResult.needsPermission;
      }
      if (res == 'LAUNCHED') {
        return InstallLaunchResult.launched;
      }
      lastError = 'Installation konnte nicht gestartet werden.';
      return InstallLaunchResult.error;
    } catch (_) {
      lastError = 'Installation konnte nicht gestartet werden.';
      return InstallLaunchResult.error;
    }
  }
}
