import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/repository.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Layar masuk penuh yang muncul sebelum pengguna masuk dengan Google.
class GoogleSignInScreen extends StatefulWidget {
  const GoogleSignInScreen({super.key, required this.store});

  final HubStore store;

  @override
  State<GoogleSignInScreen> createState() => _GoogleSignInScreenState();
}

class _GoogleSignInScreenState extends State<GoogleSignInScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.signInWithGoogle();
    } on HubException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          padding.top + 24,
          24,
          padding.bottom + 110,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: Logo(size: 136)),
              const SizedBox(height: 20),
              const Text(
                'Masuk untuk melanjutkan',
                style: headingStyle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Gunakan akun Google Anda untuk masuk ke SampHub.',
                style: mutedStyle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              GlassButton(
                label: 'Masuk dengan Google',
                primary: true,
                busy: _busy,
                onTap: _signIn,
              ),
              SizedBox(
                height: 36,
                child: Center(
                  child: _error == null
                      ? null
                      : Text(
                          _error!,
                          style: mutedStyle.copyWith(color: AppColors.danger),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
