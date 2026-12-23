import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../data/repository.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.store});

  final HubStore store;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Isi username dan password');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.signIn(_username.text, _password.text);
      TextInput.finishAutofillContext();
    } on HubException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, padding.top + 24, 24, padding.bottom + 110),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: Logo(size: 136)),
                const SizedBox(height: 20),
                const Text('Masuk ke akun', style: headingStyle, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                GlassField(
                  controller: _username,
                  placeholder: 'Username',
                  icon: CupertinoIcons.person,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                ),
                const SizedBox(height: 12),
                GlassField(
                  controller: _password,
                  placeholder: 'Password',
                  icon: CupertinoIcons.lock,
                  obscure: _hidden,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _submit(),
                  suffix: CupertinoButton(
                    padding: const EdgeInsets.only(right: 8),
                    onPressed: () => setState(() => _hidden = !_hidden),
                    child: Icon(
                      _hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                      size: 19,
                      color: AppColors.muted,
                      semanticLabel: _hidden ? 'Tampilkan password' : 'Sembunyikan password',
                    ),
                  ),
                ),
                SizedBox(
                  height: 40,
                  child: Center(
                    child: _error == null
                        ? null
                        : Text(_error!, style: mutedStyle.copyWith(color: AppColors.danger)),
                  ),
                ),
                GlassButton(label: 'Masuk', primary: true, busy: _busy, onTap: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
