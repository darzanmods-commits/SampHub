import 'dart:async';

import 'package:flutter/foundation.dart';

import 'account.dart';
import 'device.dart';
import 'repository.dart';
import 'script.dart';

/// State bersama untuk beranda dan dashboard.
class HubStore extends ChangeNotifier {
  HubStore(this.repository) {
    _signedOut = repository.signedOut.listen((_) {
      account = null;
      notifyListeners();
    });
    refresh();
  }

  final HubRepository repository;
  late final StreamSubscription<void> _signedOut;

  List<Script> scripts = const [];
  bool loading = true;
  String? error;
  Account? account;

  Future<void> refresh() async {
    await refreshAccount();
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
      account = await repository.currentAccount();
      notifyListeners();
    } on HubException {
      // Sedang luring: pertahankan akun yang ada.
    }
  }

  Future<void> signIn(String username, String password) async {
    account = await repository.signIn(username, password);
    notifyListeners();
  }

  Future<void> signOut() async {
    await repository.signOut();
    account = null;
    notifyListeners();
  }

  Future<void> updateAccount({required String current, required String username, String? password}) async {
    await repository.updateAccount(current: current, username: username, password: password);
    account = Account(username, account!.role);
    notifyListeners();
  }

  /// [file] diunggah dulu dan tautannya menggantikan tautan di [draft].
  Future<void> save(ScriptDraft draft, {String? id, PickedFile? file}) async {
    final previous = _urlOf(id);
    String? uploaded;
    if (file != null) {
      uploaded = await repository.uploadFile(file);
      draft = draft.withUrl(uploaded);
    }
    try {
      await repository.saveScript(draft, id: id);
    } on HubException {
      if (uploaded != null) await _discard(uploaded);
      rethrow;
    }
    if (previous != null && previous != draft.downloadUrl) await _discard(previous);
    await refresh();
  }

  Future<void> delete(String id) async {
    final url = _urlOf(id);
    await repository.deleteScript(id);
    if (url != null) await _discard(url);
    await refresh();
  }

  String? _urlOf(String? id) => scripts.where((s) => s.id == id).firstOrNull?.downloadUrl;

  /// Gagal membersihkan file lama tidak membatalkan perubahan script.
  Future<void> _discard(String url) async {
    try {
      await repository.removeFile(url);
    } on HubException {
      // File tertinggal di Storage, tidak berdampak ke pengguna.
    }
  }

  @override
  void dispose() {
    _signedOut.cancel();
    super.dispose();
  }
}
