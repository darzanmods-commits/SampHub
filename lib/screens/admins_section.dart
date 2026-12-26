import 'package:cupertino_ui/cupertino_ui.dart';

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
    final created = await showGlassSheet<bool>(
      context,
      builder: (_) => _NewAdminForm(widget.repository),
    );
    if (created ?? false) await load();
  }

  Future<void> _delete(AdminEntry admin) async {
    if (!await confirm(
      context,
      title: 'Hapus admin "${admin.username}"?',
      action: 'Hapus',
    )) {
      return;
    }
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
        GlassButton(
          label: 'Tambah admin',
          icon: CupertinoIcons.person_add,
          primary: true,
          onTap: _add,
        ),
        const SizedBox(height: 18),
        if (_error != null) ...[
          Text(_error!, style: mutedStyle.copyWith(color: AppColors.danger)),
          const SizedBox(height: 12),
        ],
        if (admins == null && _error == null)
          const Padding(
            padding: EdgeInsets.all(32),
            child: CupertinoActivityIndicator(radius: 14),
          )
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

class _AdminCard extends StatelessWidget {
  const _AdminCard(this.admin, {required this.onDelete});

  final AdminEntry admin;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Glass(
    blur: false,
    radius: 22,
    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                admin.username,
                style: strongStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              const Text('Masuk dengan Google', style: mutedStyle),
            ],
          ),
        ),
        CupertinoButton(
          padding: const EdgeInsets.all(10),
          onPressed: onDelete,
          child: const Icon(
            CupertinoIcons.trash,
            size: 20,
            color: AppColors.danger,
            semanticLabel: 'Hapus',
          ),
        ),
      ],
    ),
  );
}

class _NewAdminForm extends StatefulWidget {
  const _NewAdminForm(this.repository);

  final HubRepository repository;

  @override
  State<_NewAdminForm> createState() => _NewAdminFormState();
}

class _NewAdminFormState extends State<_NewAdminForm> {
  final _email = TextEditingController();
  Role _role = Role.admin;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final email = _email.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      return showToast(context, 'Masukkan email Google yang valid');
    }
    setState(() => _busy = true);
    try {
      await widget.repository.createAdmin(email, _role.name);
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Admin baru', style: headingStyle),
      const SizedBox(height: 16),
      GlassField(
        controller: _email,
        placeholder: 'Email Google',
        icon: CupertinoIcons.mail,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: 12),
      GlassSegments<Role>(
        values: Role.values,
        selected: _role,
        labelOf: (r) => r.label,
        onChanged: (r) => setState(() => _role = r),
      ),
      const SizedBox(height: 18),
      GlassButton(
        label: 'Buat admin',
        primary: true,
        busy: _busy,
        onTap: _save,
      ),
    ],
  );
}
