import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'device.dart';

/// Diisi workflow build lewat --dart-define.
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.4');

const _releases = 'https://github.com/darzanmods-commits/SampHub/releases';

/// File ini diterbitkan workflow di setiap rilis GitHub.
final _manifest = Uri.parse('$_releases/latest/download/update.json');

/// Membandingkan versi per angka, sehingga 1.10 lebih baru dari 1.9.
bool isNewerVersion(String candidate, String current) {
  List<int> parts(String v) => [
    for (final p in v.split('.')) int.tryParse(p) ?? 0,
  ];
  final a = parts(candidate);
  final b = parts(current);
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.notes,
    required this.url,
  });

  /// Hanya menerima tautan unduhan dari rilis repositori ini.
  static UpdateInfo? tryParse(String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final url = json['url'] as String;
      if (!url.startsWith('$_releases/download/')) return null;
      return UpdateInfo(
        version: json['version'] as String,
        notes: (json['notes'] as List).cast<String>(),
        url: url,
      );
    } catch (_) {
      return null;
    }
  }

  final String version;
  final List<String> notes;
  final String url;
}

enum UpdateStatus { unknown, checking, latest, available, failed }

class Updates extends ChangeNotifier {
  Updates({
    http.Client? client,
    this.current = appVersion,
    this.files = const AndroidFiles(),
  }) : _client = client ?? http.Client();

  final DeviceFiles files;

  final http.Client _client;
  final String current;

  UpdateStatus status = UpdateStatus.unknown;
  UpdateInfo? available;

  Future<void> check() async {
    if (status == UpdateStatus.checking) return;
    _set(UpdateStatus.checking);
    try {
      final response = await _client
          .get(_manifest)
          .timeout(const Duration(seconds: 12));
      // 404 berarti belum ada rilis sama sekali.
      if (response.statusCode == 404) return _set(UpdateStatus.latest);
      final info = response.statusCode == 200
          ? UpdateInfo.tryParse(utf8.decode(response.bodyBytes))
          : null;
      if (info == null) return _set(UpdateStatus.failed);
      final newer = isNewerVersion(info.version, current);
      if (info.version != available?.version) {
        downloaded = false;
        problem = null;
      }
      available = newer ? info : null;
      _set(newer ? UpdateStatus.available : UpdateStatus.latest);
    } catch (_) {
      _set(UpdateStatus.failed);
    }
  }

  /// Bagian yang sudah terunduh (0 sampai 1), null jika tidak sedang mengunduh.
  double? progress;

  /// APK sudah lengkap dan tinggal dipasang.
  bool downloaded = false;

  /// Pesan untuk pop up bila unduhan atau pemasangan belum berhasil.
  String? problem;

  /// Mengunduh APK di dalam aplikasi lalu membuka pemasang Android.
  Future<void> downloadAndInstall() async {
    final info = available;
    if (info == null || progress != null) return;
    progress = 0;
    problem = null;
    notifyListeners();
    try {
      final dir = Directory(await files.updatesDir());
      final apk = File(
        '${dir.path}/SampHub-${Uri.encodeComponent(info.version)}.apk',
      );
      if (!await apk.exists()) await _download(info, dir, apk);
      downloaded = true;
      progress = null;
      notifyListeners();
      if (!await files.install(apk.path)) {
        problem = 'Izinkan pemasangan dari SampHub, lalu tekan Pasang.';
      }
    } catch (_) {
      problem = downloaded
          ? 'APK tidak bisa dipasang.'
          : 'Unduhan gagal, periksa koneksi lalu coba lagi.';
    }
    progress = null;
    notifyListeners();
  }

  Future<void> _download(UpdateInfo info, Directory dir, File apk) async {
    // Buang APK versi lama dan unduhan yang terputus.
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);

    const patience = Duration(seconds: 30);
    final response = await _client
        .send(http.Request('GET', Uri.parse(info.url)))
        .timeout(patience);
    if (response.statusCode != 200) {
      throw HttpException('status ${response.statusCode}');
    }
    final total = response.contentLength ?? 0;
    final part = File('${apk.path}.part');
    final sink = part.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream.timeout(patience)) {
        sink.add(chunk);
        received += chunk.length;
        final value = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
        // Cukup perbarui tampilan setiap satu persen.
        if (value - progress! >= 0.01) {
          progress = value;
          notifyListeners();
        }
      }
    } finally {
      await sink.close();
    }
    if (total > 0 && received != total) {
      throw const HttpException('unduhan tidak lengkap');
    }
    await part.rename(apk.path);
  }

  void _set(UpdateStatus value) {
    status = value;
    notifyListeners();
  }
}
