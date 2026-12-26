import 'dart:async';

import 'package:samphub/data/account.dart';
import 'package:samphub/data/community.dart';
import 'package:samphub/data/device.dart';
import 'package:samphub/data/repository.dart';
import 'package:samphub/data/script.dart';

class FakeRepository implements HubRepository {
  FakeRepository({this.account, List<Script>? scripts})
    : scripts = scripts ?? sampleScripts();

  List<Script> scripts;
  Account? account;
  List<AdminEntry> admins = const [
    AdminEntry(id: 'a1', username: 'budi', password: null),
    AdminEntry(id: 'a2', username: 'sari.mod', password: null),
  ];

  final _signedInCtl = StreamController<bool>.broadcast();
  bool _signedIn = false;

  @override
  Stream<bool> get signedIn => _signedInCtl.stream;

  @override
  Future<bool> isSignedIn() async => _signedIn;

  @override
  Stream<void> get signedOut => const Stream.empty();

  @override
  Future<Account?> currentAccount() async => _signedIn ? account : null;

  @override
  Future<List<Script>> fetchScripts() async => List.of(scripts);

  @override
  Future<void> signInWithGoogle() async {
    _signedIn = true;
    _signedInCtl.add(true);
  }

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _signedInCtl.add(false);
    account = null;
  }

  @override
  Future<List<AdminEntry>> fetchAdmins() async => List.of(admins);

  @override
  Future<void> createAdmin(String email, String role) async => admins = [
    AdminEntry(id: email, username: email, password: null),
    ...admins,
  ];

  @override
  Future<void> deleteAdmin(String id) async =>
      admins = admins.where((a) => a.id != id).toList();

  @override
  Future<void> saveScript(ScriptDraft draft, {String? id}) async {
    scripts = [
      Script(
        id: id ?? 'baru',
        title: draft.title,
        description: draft.description,
        category: draft.category,
        downloadUrl: draft.downloadUrl,
        imageUrl: draft.imageUrl,
        createdAt: DateTime(2026, 12, 23),
      ),
      ...scripts.where((s) => s.id != id),
    ];
  }

  final removed = <String>[];

  @override
  Future<String> uploadFile(PickedFile file) async =>
      '${storagePrefix}scripts/1/${safeFileName(file.name)}?download=';

  @override
  Future<String> uploadImage(PickedFile file) async =>
      '${storagePrefix}previews/1/${safeFileName(file.name)}';

  String? blockedReason;

  @override
  Future<String?> checkIn({
    required String id,
    required String model,
    required String version,
  }) async => blockedReason;

  List<DeviceEntry> devices = [
    DeviceEntry(
      id: 'abc123def456',
      model: 'Xiaomi 13',
      appVersion: '1.3',
      lastSeen: DateTime(2026, 12, 23),
    ),
  ];

  @override
  Future<List<DeviceEntry>> fetchDevices() async => List.of(devices);

  @override
  Future<void> setDeviceBlock(String id, String? reason) async => devices = [
    for (final d in devices)
      d.id == id
          ? DeviceEntry(
              id: d.id,
              model: d.model,
              appVersion: d.appVersion,
              lastSeen: d.lastSeen,
              blocked: reason != null,
              reason: reason,
            )
          : d,
  ];

  List<Announcement> announcements = [];

  @override
  Future<List<Announcement>> fetchAnnouncements() async =>
      List.of(announcements);

  @override
  Future<void> postAnnouncement(
    String title,
    String description,
    int hours,
  ) async {
    final now = DateTime(2026, 12, 23, 10);
    announcements = [
      Announcement(
        id: title,
        title: title,
        description: description,
        author: account!.username,
        createdAt: now,
        expiresAt: now.add(Duration(hours: hours)),
      ),
      ...announcements,
    ];
  }

  @override
  Future<void> deleteAnnouncement(String id) async =>
      announcements = announcements.where((a) => a.id != id).toList();

  @override
  Future<void> removeFile(String url) async => removed.add(url);

  @override
  Future<void> deleteScript(String id) async =>
      scripts = scripts.where((s) => s.id != id).toList();
}

/// Data contoh, hanya untuk pengujian dan tangkapan layar.
List<Script> sampleScripts() => [
  for (final (i, item) in const [
    (
      'Auto Login',
      'Masuk server otomatis dengan akun tersimpan.',
      ScriptCategory.monetloader,
    ),
    (
      'Speedometer HD',
      'Indikator kecepatan dan kondisi kendaraan.',
      ScriptCategory.cleo,
    ),
    (
      'AML Fix Crash',
      'Perbaikan crash saat memuat tekstur.',
      ScriptCategory.aml,
    ),
  ].indexed)
    Script(
      id: '$i',
      title: item.$1,
      description: item.$2,
      category: item.$3,
      downloadUrl: 'https://example.com/file$i.zip',
      createdAt: DateTime(2026, 12, 20 - i),
    ),
];
