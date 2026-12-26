import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

class BlockedGate extends StatelessWidget {
  const BlockedGate({super.key, required this.store, required this.child});

  final HubStore store;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final reason = store.blockedReason;
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeFocus(excluding: reason != null, child: child),
            if (reason != null) _BlockedPopup(store: store, reason: reason),
          ],
        );
      },
    );
  }
}

class _BlockedPopup extends StatelessWidget {
  const _BlockedPopup({required this.store, required this.reason});

  final HubStore store;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return BlockSemantics(
      child: ColoredBox(
        color: const Color(0xF205070D),
        child: DefaultTextStyle(
          style: appTheme.textTheme.textStyle,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Glass(
                  radius: 32,
                  opacity: 2,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: Logo(size: 64)),
                      const SizedBox(height: 16),
                      const Text(
                        'Akses diblokir',
                        style: headingStyle,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        reason.isEmpty
                            ? 'Perangkat ini tidak bisa memakai SampHub.'
                            : reason,
                        style: mutedStyle.copyWith(fontSize: 15),
                        textAlign: TextAlign.center,
                      ),
                      if (store.deviceId != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          'ID perangkat: ${store.deviceId}',
                          style: captionStyle,
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 20),
                      GlassButton(label: 'Coba lagi', onTap: store.refresh),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
