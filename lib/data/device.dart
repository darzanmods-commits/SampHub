import 'package:flutter/services.dart';

class PickedFile {
  const PickedFile({
    required this.path,
    required this.name,
    required this.size,
  });

  final String path;
  final String name;
  final int size;
}

/// Ukuran maksimum file script, sama dengan batas bucket di Supabase.
const maxFileSize = 50 * 1024 * 1024;

/// Foto preview diperkecil di Android sebelum diunggah.
const maxImageSize = 5 * 1024 * 1024;

/// Identitas dan penyimpanan kecil di HP.
abstract class Device {
  /// Android ID: tetap sama setelah pasang ulang, berubah jika HP direset.
  Future<({String id, String model})?> identity();

  Future<String?> read(String key);

  /// [value] null menghapus.
  Future<void> write(String key, String? value);
}

/// Tanpa identitas perangkat dan tidak disimpan ke disk, untuk pengujian.
class MemoryDevice implements Device {
  MemoryDevice({this.id});

  final String? id;
  final values = <String, String>{};

  @override
  Future<({String id, String model})?> identity() async =>
      id == null ? null : (id: id!, model: 'Uji');

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

class AndroidDevice implements Device {
  const AndroidDevice();

  @override
  Future<({String id, String model})?> identity() async {
    final info = await AndroidFiles._channel.invokeMapMethod<String, String>(
      'device',
    );
    return info == null ? null : (id: info['id']!, model: info['model']!);
  }

  @override
  Future<String?> read(String key) =>
      AndroidFiles._channel.invokeMethod<String>('read', {'key': key});

  @override
  Future<void> write(String key, String? value) => AndroidFiles._channel
      .invokeMethod<void>('write', {'key': key, 'value': value});
}

/// Fungsi Android yang dipakai aplikasi, lihat MainActivity.kt.
abstract class DeviceFiles {
  /// Null jika pengguna batal memilih.
  Future<PickedFile?> pick({bool image = false});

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
  Future<PickedFile?> pick({bool image = false}) async {
    final file = await _channel.invokeMapMethod<String, Object?>('pick', {
      'maxSize': image ? maxImageSize : maxFileSize,
      'image': image,
    });
    if (file == null) return null;
    return PickedFile(
      path: file['path']! as String,
      name: file['name']! as String,
      size: file['size']! as int,
    );
  }

  @override
  Future<String> updatesDir() async =>
      (await _channel.invokeMethod<String>('updatesDir'))!;

  @override
  Future<bool> install(String path) async =>
      await _channel.invokeMethod<bool>('install', {'path': path}) ?? false;
}
