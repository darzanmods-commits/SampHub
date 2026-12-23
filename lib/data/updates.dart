import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Diisi workflow build lewat --dart-define.
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.1');

const _releases = 'https://github.com/darzanmods-commits/SampHub/releases';

/// File ini diterbitkan workflow di setiap rilis GitHub.
final _manifest = Uri.parse('$_releases/latest/download/update.json');

/// Membandingkan versi per angka, sehingga 1.10 lebih baru dari 1.9.
bool isNewerVersion(String candidate, String current) {
  List<int> parts(String v) => [for (final p in v.split('.')) int.tryParse(p) ?? 0];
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
  const UpdateInfo({required this.version, required this.notes, required this.url});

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
  Updates({http.Client? client, this.current = appVersion}) : _client = client ?? http.Client();

  final http.Client _client;
  final String current;

  UpdateStatus status = UpdateStatus.unknown;
  UpdateInfo? available;

  Future<void> check() async {
    if (status == UpdateStatus.checking) return;
    _set(UpdateStatus.checking);
    try {
      final response = await _client.get(_manifest).timeout(const Duration(seconds: 12));
      // 404 berarti belum ada rilis sama sekali.
      if (response.statusCode == 404) return _set(UpdateStatus.latest);
      final info = response.statusCode == 200 ? UpdateInfo.tryParse(utf8.decode(response.bodyBytes)) : null;
      if (info == null) return _set(UpdateStatus.failed);
      final newer = isNewerVersion(info.version, current);
      available = newer ? info : null;
      _set(newer ? UpdateStatus.available : UpdateStatus.latest);
    } catch (_) {
      _set(UpdateStatus.failed);
    }
  }

  void _set(UpdateStatus value) {
    status = value;
    notifyListeners();
  }
}
