import 'dart:async';

import 'package:flutter/foundation.dart';

import 'repository.dart';
import 'script.dart';

/// State bersama untuk beranda dan dashboard.
class HubStore extends ChangeNotifier {
  HubStore(this.repository) : admin = repository.currentAdmin {
    _signedOut = repository.signedOut.listen((_) {
      admin = null;
      notifyListeners();
    });
    refresh();
  }

  final HubRepository repository;
  late final StreamSubscription<void> _signedOut;

  List<Script> scripts = const [];
  bool loading = true;
  String? error;
  String? admin;

  Future<void> refresh() async {
    try {
      scripts = await repository.fetchScripts();
      error = null;
    } on HubException catch (e) {
      error = e.message;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> signIn(String username, String password) async {
    admin = await repository.signIn(username, password);
    notifyListeners();
  }

  Future<void> signOut() async {
    await repository.signOut();
    admin = null;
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
