import 'package:cupertino_ui/cupertino_ui.dart';

import '../config.dart';

enum ScriptCategory {
  monetloader('MonetLoader', Color(0xFF4DA3FF)),
  cleo('CLEO', Color(0xFFFFB45C)),
  aml('AML', Color(0xFF52D9A8));

  const ScriptCategory(this.label, this.color);

  final String label;
  final Color color;
}

class Script {
  const Script({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.downloadUrl,
    required this.createdAt,
  });

  factory Script.fromJson(Map<String, dynamic> json) => Script(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    category: ScriptCategory.values.byName(json['category'] as String),
    downloadUrl: json['download_url'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );

  final String id;
  final String title;
  final String description;
  final ScriptCategory category;
  final String downloadUrl;
  final DateTime createdAt;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty || title.toLowerCase().contains(q) || description.toLowerCase().contains(q);
  }
}

class ScriptDraft {
  const ScriptDraft({
    required this.title,
    required this.description,
    required this.category,
    required this.downloadUrl,
  });

  final String title;
  final String description;
  final ScriptCategory category;
  final String downloadUrl;

  ScriptDraft withUrl(String url) =>
      ScriptDraft(title: title, description: description, category: category, downloadUrl: url);

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'category': category.name,
    'download_url': downloadUrl,
  };
}

/// Hanya tautan http/https dengan host yang diterima.
Uri? parseDownloadUrl(String input) {
  final value = input.trim();
  if (value.contains(RegExp(r'\s'))) return null;
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return null;
  return uri.isScheme('http') || uri.isScheme('https') ? uri : null;
}

/// Awalan URL publik file yang diunggah lewat aplikasi.
const uploadPrefix = '$supabaseUrl/storage/v1/object/public/scripts/';

/// Lokasi file di bucket, atau null jika [url] adalah tautan luar.
String? uploadedPath(String url) {
  if (!url.startsWith(uploadPrefix)) return null;
  final path = url.substring(uploadPrefix.length).split('?').first;
  return path.isEmpty ? null : path;
}

/// Nama file yang aman dipakai di Storage.
String safeFileName(String name) {
  final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_').replaceAll(RegExp(r'^\.+'), '');
  if (safe.isEmpty) return 'file';
  // Ambil bagian akhir supaya ekstensi tetap ada.
  return safe.length > 100 ? safe.substring(safe.length - 100) : safe;
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
