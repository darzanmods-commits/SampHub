import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'account.dart';
import 'community.dart';
import 'device.dart';
import 'repository.dart';
import 'script.dart';
import 'updates.dart';

/// State bersama untuk beranda dan dashboard.
class HubStore extends ChangeNotifier {
  HubStore(this.repository, {Device? device})
    : device = device ?? MemoryDevice() {
    _signedOut = repository.signedOut.listen((_) {
      account = null;
      notifyListeners();
    });
    _signedInSub = repository.signedIn.listen((_) {
      refreshAccount();
    });
    _start();
  }

  final HubRepository repository;
  final Device device;
  late final StreamSubscription<void> _signedOut;
  late final StreamSubscription<void> _signedInSub;

  List<Script> scripts = const [];
  bool loading = true;
  String? error;
  Account? account;

  /// True setelah pengguna masuk dengan Google.
  bool signedIn = false;

  /// Alasan blokir, null jika perangkat boleh memakai aplikasi.
  String? blockedReason;
  String? deviceId;

  List<Announcement> announcements = const [];

  /// Waktu pengumuman terbaru yang sudah dibuka pengguna.
  int _inboxSeen = 0;

  bool get hasUnread =>
      announcements.any((a) => a.createdAt.millisecondsSinceEpoch > _inboxSeen);

  Future<void> _start() async {
    // Blokir terakhir tetap berlaku walau aplikasi dibuka tanpa internet.
    blockedReason = await device.read('blocked');
    _inboxSeen = int.tryParse(await device.read('inbox_seen') ?? '') ?? 0;
    notifyListeners();
    await refresh();
  }

  Future<void> checkIn() async {
    final info = await device.identity();
    if (info == null) return;
    deviceId = info.id;
    try {
      blockedReason = await repository.checkIn(
        id: info.id,
        model: info.model,
        version: appVersion,
      );
      await device.write('blocked', blockedReason);
      notifyListeners();
    } on HubException {
      // Luring: pertahankan status terakhir.
    }
  }

  Future<void> refreshAnnouncements() async {
    try {
      announcements = await repository.fetchAnnouncements();
      notifyListeners();
    } on HubException {
      // Pertahankan daftar terakhir.
    }
  }

  Future<void> markInboxSeen() async {
    if (!hasUnread) return;
    _inboxSeen = announcements
        .map((a) => a.createdAt.millisecondsSinceEpoch)
        .reduce(math.max);
    notifyListeners();
    await device.write('inbox_seen', '$_inboxSeen');
  }

  Future<void> refresh() async {
    await refreshAccount();
    await checkIn();
    await refreshAnnouncements();
    try {
      scripts = await repository.fetchScripts();
      error = null;
    } on HubException catch (e) {
      error = e.message;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refreshAccount() async {
    try {
      signedIn = await repository.isSignedIn();
      account = signedIn ? await repository.currentAccount() : null;
      notifyListeners();
    } on HubException {
      // Sedang luring: pertahankan akun yang ada.
    }
  }

  Future<void> signInWithGoogle() async {
    await repository.signInWithGoogle();
    notifyListeners();
  }

  Future<void> signOut() async {
    await repository.signOut();
    account = null;
    signedIn = false;
    notifyListeners();
  }

  /// [file] dan [image] diunggah dulu, lalu tautannya dipakai menggantikan isi [draft].
  Future<void> save(
    ScriptDraft draft, {
    String? id,
    PickedFile? file,
    PickedFile? image,
  }) async {
    final previous = _scriptOf(id);
    final uploaded = <String>[];
    try {
      if (file != null) {
        uploaded.add(await repository.uploadFile(file));
        draft = draft.copyWith(downloadUrl: uploaded.last);
      }
      if (image != null) {
        uploaded.add(await repository.uploadImage(image));
        draft = draft.copyWith(imageUrl: uploaded.last);
      }
      await repository.saveScript(draft, id: id);
    } on HubException {
      for (final url in uploaded) {
        await _discard(url);
      }
      rethrow;
    }
    if (previous != null) {
      if (previous.downloadUrl != draft.downloadUrl) {
        await _discard(previous.downloadUrl);
      }
      if (previous.imageUrl != draft.imageUrl) {
        await _discard(previous.imageUrl);
      }
    }
    await refresh();
  }

  Future<void> delete(String id) async {
    final script = _scriptOf(id);
    await repository.deleteScript(id);
    await _discard(script?.downloadUrl);
    await _discard(script?.imageUrl);
    await refresh();
  }

  Script? _scriptOf(String? id) => scripts.where((s) => s.id == id).firstOrNull;

  /// Gagal membersihkan file lama tidak membatalkan perubahan script.
  Future<void> _discard(String? url) async {
    if (url == null) return;
    try {
      await repository.removeFile(url);
    } on HubException {
      // File tertinggal di Storage, tidak berdampak ke pengguna.
    }
  }

  @override
  void dispose() {
    _signedOut.cancel();
    _signedInSub.cancel();
    super.dispose();
  }
}
