import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

Future<void> showPasswordSheet(BuildContext context, HubRepository repository) {
  return showGlassSheet<void>(context, builder: (_) => _PasswordForm(repository));
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm(this.repository);

  final HubRepository repository;

  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_next.text.length < 8) return showToast(context, 'Password baru minimal 8 karakter');
    if (_next.text != _repeat.text) return showToast(context, 'Konfirmasi password tidak sama');
    setState(() => _busy = true);
    try {
      await widget.repository.changePassword(_current.text, _next.text);
      if (!mounted) return;
      showToast(context, 'Password diganti');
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
        const Text('Ganti password', style: headingStyle),
        const SizedBox(height: 16),
        GlassField(controller: _current, placeholder: 'Password lama', obscure: true),
        const SizedBox(height: 10),
        GlassField(controller: _next, placeholder: 'Password baru', obscure: true),
        const SizedBox(height: 10),
        GlassField(controller: _repeat, placeholder: 'Ulangi password baru', obscure: true),
        const SizedBox(height: 18),
        GlassButton(label: 'Simpan', primary: true, busy: _busy, onTap: _save),
      ],
    );
  }
}
