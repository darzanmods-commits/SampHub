import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/updates.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/links.dart';
import 'update_sheet.dart';

const discordUrl = 'https://discord.gg/bqsdeEpSPa';
const whatsappUrl = 'https://whatsapp.com/channel/0029VbEHUlR4dTnCsSSxhU1o';

const _description =
    'SampHub dibuat agar pemain GTA SA-MP lebih mudah menemukan script MonetLoader, CLEO, dan AML. '
    'Semua file dikumpulkan di satu tempat dengan penjelasan dan link download yang jelas, '
    'sehingga tidak perlu lagi mencari tautan yang tercecer di grup atau video.';

const _discordIcon = IconData(0xE001, fontFamily: 'BrandIcons');
const _whatsappIcon = IconData(0xE002, fontFamily: 'BrandIcons');

class AboutPage extends StatelessWidget {
  const AboutPage({super.key, required this.updates});

  final Updates updates;

  @override
  Widget build(BuildContext context) {
    return PageScroll(
      slivers: [
        SliverContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              const _ProfileHeader(),
              const SizedBox(height: 10),
              const Text(
                'Ravvion',
                style: titleStyle,
                textAlign: TextAlign.center,
              ),
              const Text(
                'Pembuat SampHub',
                style: mutedStyle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Glass(
                blur: false,
                padding: const EdgeInsets.all(18),
                child: Text(
                  _description,
                  style: mutedStyle.copyWith(fontSize: 15, height: 1.55),
                ),
              ),
              const SizedBox(height: 18),
              const Text('Komunitas', style: strongStyle),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      label: 'Discord',
                      icon: _discordIcon,
                      onTap: () => openLink(context, discordUrl),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassButton(
                      label: 'WhatsApp',
                      icon: _whatsappIcon,
                      onTap: () => openLink(context, whatsappUrl),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _VersionCard(updates),
              const SizedBox(height: 12),
              const Text(
                'Untuk keamanan, SampHub mencatat ID perangkat, model HP, dan versi aplikasi.',
                style: captionStyle,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  static const _avatar = 112.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: _avatar / 2),
          child: Glass(
            blur: false,
            radius: 28,
            padding: const EdgeInsets.all(5),
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(23),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.asset(
                  'assets/images/banner.jpg',
                  fit: BoxFit.cover,
                  semanticLabel: 'Banner',
                ),
              ),
            ),
          ),
        ),
        Glass(
          radius: _avatar / 2,
          padding: const EdgeInsets.all(5),
          child: ClipOval(
            child: Image.asset(
              'assets/images/profile.jpg',
              width: _avatar - 10,
              height: _avatar - 10,
              fit: BoxFit.cover,
              semanticLabel: 'Foto profil Ravvion',
            ),
          ),
        ),
      ],
    );
  }
}

class _VersionCard extends StatelessWidget {
  const _VersionCard(this.updates);

  final Updates updates;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: updates,
      builder: (context, _) {
        final update = updates.available;
        final status = switch (updates.status) {
          UpdateStatus.unknown => null,
          UpdateStatus.checking => 'Memeriksa pembaruan…',
          UpdateStatus.latest => 'Sudah versi terbaru',
          UpdateStatus.available => 'Versi ${update!.version} tersedia',
          UpdateStatus.failed => 'Tidak bisa memeriksa pembaruan',
        };
        return Glass(
          blur: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Logo(size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Versi ${updates.current}', style: strongStyle),
                        if (status != null) Text(status, style: mutedStyle),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GlassButton(
                label: update == null ? 'Cek pembaruan' : 'Lihat pembaruan',
                primary: update != null,
                busy: updates.status == UpdateStatus.checking,
                onTap: update == null
                    ? updates.check
                    : () => showUpdateSheet(context, updates),
              ),
            ],
          ),
        );
      },
    );
  }
}
