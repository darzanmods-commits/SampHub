import 'package:flutter/services.dart';

class PickedFile {
  const PickedFile({required this.path, required this.name, required this.size});

  final String path;
  final String name;
  final int size;
}

/// Ukuran maksimum file script, sama dengan batas bucket di Supabase.
const maxFileSize = 50 * 1024 * 1024;

/// Fungsi Android yang dipakai aplikasi, lihat MainActivity.kt.
abstract class DeviceFiles {
  /// Null jika pengguna batal memilih.
  Future<PickedFile?> pick();

  /// Folder sementara untuk APK pembaruan.
  Future<String> updatesDir();

  /// Membuka pemasang Android. False jika izin memasang belum diberikan;
  /// pengaturan izinnya sudah dibukakan.
  Future<bool> install(String path);
}

class AndroidFiles implements DeviceFiles {
  const AndroidFiles();

  static const _channel = MethodChannel('samphub/files');

  @override
  Future<PickedFile?> pick() async {
    final file = await _channel.invokeMapMethod<String, Object?>('pick', {'maxSize': maxFileSize});
    if (file == null) return null;
    return PickedFile(
      path: file['path']! as String,
      name: file['name']! as String,
      size: file['size']! as int,
    );
  }

  @override
  Future<String> updatesDir() async => (await _channel.invokeMethod<String>('updatesDir'))!;

  @override
  Future<bool> install(String path) async =>
      await _channel.invokeMethod<bool>('install', {'path': path}) ?? false;
}
