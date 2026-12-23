import 'dart:async';

import 'package:flutter/foundation.dart';

import 'account.dart';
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

  Future<void> save(ScriptDraft draft, {String? id}) async {
    await repository.saveScript(draft, id: id);
    await refresh();
  }

  Future<void> delete(String id) async {
    await repository.deleteScript(id);
    await refresh();
  }

  @override
  void dispose() {
    _signedOut.cancel();
    super.dispose();
  }
}
