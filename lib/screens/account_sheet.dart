import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/account.dart';
import '../data/repository.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Ganti username dan password akun sendiri.
Future<void> showAccountSheet(BuildContext context, HubStore store) {
  return showGlassSheet<void>(context, builder: (_) => _AccountForm(store));
}

class _AccountForm extends StatefulWidget {
  const _AccountForm(this.store);

  final HubStore store;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  late final _username = TextEditingController(text: widget.store.account?.username);
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final username = _username.text.trim();
    final password = _next.text.isEmpty ? null : _next.text;
    final error =
        usernameError(username) ??
        (password == null ? null : passwordError(password)) ??
        (_next.text == _repeat.text ? null : 'Konfirmasi password tidak sama') ??
        (_current.text.isEmpty ? 'Isi password saat ini' : null);
    if (error != null) return showToast(context, error);

    setState(() => _busy = true);
    try {
      await widget.store.updateAccount(current: _current.text, username: username, password: password);
      if (!mounted) return;
      showToast(context, 'Akun diperbarui');
      Navigator.pop(context);
    } on HubException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Akun saya', style: headingStyle),
        if (widget.store.account?.role == Role.admin) ...[
          const SizedBox(height: 4),
          const Text('Developer dapat melihat password akun admin.', style: mutedStyle),
        ],
        const SizedBox(height: 16),
        GlassField(controller: _username, placeholder: 'Username', icon: CupertinoIcons.person),
        const SizedBox(height: 10),
        GlassField(controller: _next, placeholder: 'Password baru (opsional)', obscure: true),
        const SizedBox(height: 10),
        GlassField(controller: _repeat, placeholder: 'Ulangi password baru', obscure: true),
        const SizedBox(height: 10),
        GlassField(controller: _current, placeholder: 'Password saat ini', obscure: true),
        const SizedBox(height: 18),
        GlassButton(label: 'Simpan', primary: true, busy: _busy, onTap: _save),
      ],
    );
  }
}
