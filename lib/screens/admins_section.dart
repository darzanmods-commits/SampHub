import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../data/account.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Daftar akun admin. Hanya ditampilkan untuk developer.
class AdminsSection extends StatefulWidget {
  const AdminsSection({super.key, required this.repository});

  final HubRepository repository;

  @override
  State<AdminsSection> createState() => AdminsSectionState();
}

class AdminsSectionState extends State<AdminsSection> {
  List<AdminEntry>? _admins;
  String? _error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final admins = await widget.repository.fetchAdmins();
      if (!mounted) return;
      setState(() {
        _admins = admins;
        _error = null;
      });
    } on HubException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _add() async {
    final created = await showGlassSheet<bool>(context, builder: (_) => _NewAdminForm(widget.repository));
    if (created ?? false) await load();
  }

  Future<void> _delete(AdminEntry admin) async {
    if (!await confirm(context, title: 'Hapus admin "${admin.username}"?', action: 'Hapus')) return;
    try {
      await widget.repository.deleteAdmin(admin.id);
      if (mounted) showToast(context, 'Admin dihapus');
      await load();
    } on HubException catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final admins = _admins;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassButton(label: 'Tambah admin', icon: CupertinoIcons.person_add, primary: true, onTap: _add),
        const SizedBox(height: 18),
        if (_error != null) ...[
          Text(_error!, style: mutedStyle.copyWith(color: AppColors.danger)),
          const SizedBox(height: 12),
        ],
        if (admins == null && _error == null)
          const Padding(padding: EdgeInsets.all(32), child: CupertinoActivityIndicator(radius: 14))
        else if (admins != null && admins.isEmpty)
          const EmptyState(message: 'Belum ada admin')
        else
          for (final admin in admins ?? const <AdminEntry>[])
            Padding(
              key: ValueKey(admin.id),
              padding: const EdgeInsets.only(bottom: 10),
              child: _AdminCard(admin, onDelete: () => _delete(admin)),
            ),
      ],
    );
  }
}

class _AdminCard extends StatefulWidget {
  const _AdminCard(this.admin, {required this.onDelete});

  final AdminEntry admin;
  final VoidCallback onDelete;

  @override
  State<_AdminCard> createState() => _AdminCardState();
}

class _AdminCardState extends State<_AdminCard> {
  bool _visible = false;

  Widget _button(IconData icon, String label, VoidCallback onPressed, {Color? color}) {
    return CupertinoButton(
      padding: const EdgeInsets.all(9),
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Icon(icon, size: 20, color: color, semanticLabel: label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final password = widget.admin.password;
    return Glass(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.admin.username, style: strongStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                  password == null ? 'Password tidak diketahui' : (_visible ? password : '••••••••'),
                  style: mutedStyle,
                ),
              ],
            ),
          ),
          if (password != null) ...[
            _button(
              _visible ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
              _visible ? 'Sembunyikan password' : 'Tampilkan password',
              () => setState(() => _visible = !_visible),
            ),
            _button(CupertinoIcons.doc_on_doc, 'Salin akun', () async {
              await Clipboard.setData(
                ClipboardData(text: 'Username: ${widget.admin.username}\nPassword: $password'),
              );
              if (context.mounted) showToast(context, 'Akun disalin');
            }),
          ],
          _button(CupertinoIcons.trash, 'Hapus', widget.onDelete, color: AppColors.danger),
        ],
      ),
    );
  }
}

class _NewAdminForm extends StatefulWidget {
  const _NewAdminForm(this.repository);

  final HubRepository repository;

  @override
  State<_NewAdminForm> createState() => _NewAdminFormState();
}

class _NewAdminFormState extends State<_NewAdminForm> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final username = _username.text.trim();
    final error = usernameError(username) ?? passwordError(_password.text);
    if (error != null) return showToast(context, error);

    setState(() => _busy = true);
    try {
      await widget.repository.createAdmin(username, _password.text);
      if (!mounted) return;
      showToast(context, 'Admin dibuat');
      Navigator.pop(context, true);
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
        const Text('Admin baru', style: headingStyle),
        const SizedBox(height: 16),
        GlassField(controller: _username, placeholder: 'Username', icon: CupertinoIcons.person),
        const SizedBox(height: 10),
        GlassField(controller: _password, placeholder: 'Password', icon: CupertinoIcons.lock),
        const SizedBox(height: 18),
        GlassButton(label: 'Buat akun', primary: true, busy: _busy, onTap: _save),
      ],
    );
  }
}
