import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../data/community.dart';
import '../data/repository.dart';
import '../data/script.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Daftar perangkat pengguna. Hanya ditampilkan untuk developer.
class DevicesSection extends StatefulWidget {
  const DevicesSection({super.key, required this.repository});

  final HubRepository repository;

  @override
  State<DevicesSection> createState() => DevicesSectionState();
}

class DevicesSectionState extends State<DevicesSection> {
  final _search = TextEditingController();
  List<DeviceEntry>? _devices;
  String? _error;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final devices = await widget.repository.fetchDevices();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _error = null;
      });
    } on HubException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _block(DeviceEntry device) async {
    final blocked = await showGlassSheet<bool>(
      context,
      builder: (_) => _BlockForm(widget.repository, device),
    );
    if (blocked ?? false) await load();
  }

  Future<void> _restore(DeviceEntry device) async {
    if (!await confirm(
      context,
      title: 'Pulihkan akses perangkat ini?',
      action: 'Pulihkan',
    )) {
      return;
    }
    try {
      await widget.repository.setDeviceBlock(device.id, null);
      if (mounted) showToast(context, 'Akses dipulihkan');
      await load();
    } on HubException catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = _devices;
    final shown = [...?devices?.where((d) => d.matches(_search.text))];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassField(
          controller: _search,
          placeholder: 'Cari ID, model, atau username',
          icon: CupertinoIcons.search,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        if (_error != null) ...[
          Text(_error!, style: mutedStyle.copyWith(color: AppColors.danger)),
          const SizedBox(height: 12),
        ],
        if (devices == null && _error == null)
          const Padding(
            padding: EdgeInsets.all(32),
            child: CupertinoActivityIndicator(radius: 14),
          )
        else if (devices != null) ...[
          Text(
            '${devices.length} perangkat · ${devices.where((d) => d.blocked).length} diblokir',
            style: captionStyle,
          ),
          const SizedBox(height: 10),
          for (final device in shown)
            Padding(
              key: ValueKey(device.id),
              padding: const EdgeInsets.only(bottom: 10),
              child: _DeviceCard(
                device,
                onBlock: () => _block(device),
                onRestore: () => _restore(device),
              ),
            ),
        ],
      ],
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard(
    this.device, {
    required this.onBlock,
    required this.onRestore,
  });

  final DeviceEntry device;
  final VoidCallback onBlock;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    return Glass(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  device.model.isEmpty ? 'Perangkat' : device.model,
                  style: strongStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (device.blocked)
                Text(
                  'Diblokir',
                  style: captionStyle.copyWith(color: AppColors.danger),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Flexible(child: Text(device.id, style: mutedStyle)),
              CupertinoButton(
                padding: const EdgeInsets.all(6),
                minimumSize: Size.zero,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: device.id));
                  if (context.mounted) showToast(context, 'ID disalin');
                },
                child: const Icon(
                  CupertinoIcons.doc_on_doc,
                  size: 16,
                  semanticLabel: 'Salin ID',
                ),
              ),
            ],
          ),
          Text(
            [
              ?device.username,
              'versi ${device.appVersion}',
              'aktif ${formatDateTime(device.lastSeen)}',
            ].join(' · '),
            style: captionStyle,
          ),
          if (device.blocked && device.reason != null) ...[
            const SizedBox(height: 6),
            Text('Alasan: ${device.reason}', style: mutedStyle),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: CupertinoButton(
              padding: const EdgeInsets.only(left: 12, top: 8),
              minimumSize: Size.zero,
              onPressed: device.blocked ? onRestore : onBlock,
              child: Text(
                device.blocked ? 'Pulihkan' : 'Blokir',
                style: strongStyle.copyWith(
                  fontSize: 15,
                  color: device.blocked ? AppColors.accent : AppColors.danger,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockForm extends StatefulWidget {
  const _BlockForm(this.repository, this.device);

  final HubRepository repository;
  final DeviceEntry device;

  @override
  State<_BlockForm> createState() => _BlockFormState();
}

class _BlockFormState extends State<_BlockForm> {
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      return showToast(context, 'Alasan wajib diisi');
    }
    setState(() => _busy = true);
    try {
      await widget.repository.setDeviceBlock(widget.device.id, reason);
      if (!mounted) return;
      showToast(context, 'Perangkat diblokir');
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
        const Text('Blokir perangkat', style: headingStyle),
        Text('${widget.device.model} · ${widget.device.id}', style: mutedStyle),
        const SizedBox(height: 16),
        GlassField(
          controller: _reason,
          placeholder: 'Alasan, akan dilihat pengguna',
          lines: 3,
          maxLength: 500,
          keyboardType: TextInputType.multiline,
        ),
        const SizedBox(height: 18),
        GlassButton(label: 'Blokir', primary: true, busy: _busy, onTap: _save),
      ],
    );
  }
}
