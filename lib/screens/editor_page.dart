import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/repository.dart';
import '../data/script.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Form tambah / ubah script.
class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.store, this.script});

  final HubStore store;
  final Script? script;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final _title = TextEditingController(text: widget.script?.title);
  late final _link = TextEditingController(text: widget.script?.downloadUrl);
  late final _description = TextEditingController(text: widget.script?.description);
  late ScriptCategory _category = widget.script?.category ?? ScriptCategory.monetloader;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final title = _title.text.trim();
    if (title.isEmpty) return showToast(context, 'Judul wajib diisi');
    if (parseDownloadUrl(_link.text) == null) {
      return showToast(context, 'Link harus diawali http:// atau https://');
    }

    setState(() => _busy = true);
    try {
      await widget.store.save(
        ScriptDraft(
          title: title,
          description: _description.text.trim(),
          category: _category,
          downloadUrl: _link.text.trim(),
        ),
        id: widget.script?.id,
      );
      if (!mounted) return;
      showToast(context, 'Tersimpan');
      Navigator.pop(context);
    } on HubException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return CupertinoPageScaffold(
      child: AppBackground(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(18, padding.top + 12, 18, padding.bottom + 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 604),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      GlassIconButton(
                        icon: CupertinoIcons.chevron_back,
                        label: 'Kembali',
                        onTap: () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 14),
                      Text(widget.script == null ? 'Script baru' : 'Ubah script', style: headingStyle),
                    ],
                  ),
                  const SizedBox(height: 24),
                  GlassField(
                    controller: _title,
                    placeholder: 'Judul',
                    maxLength: 120,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  GlassSegments<ScriptCategory>(
                    values: ScriptCategory.values,
                    selected: _category,
                    labelOf: (c) => c.label,
                    onChanged: (c) => setState(() => _category = c),
                  ),
                  const SizedBox(height: 12),
                  GlassField(
                    controller: _link,
                    placeholder: 'Link download',
                    icon: CupertinoIcons.link,
                    keyboardType: TextInputType.url,
                    maxLength: 2000,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  GlassField(
                    controller: _description,
                    placeholder: 'Deskripsi',
                    lines: 5,
                    maxLength: 4000,
                    keyboardType: TextInputType.multiline,
                  ),
                  const SizedBox(height: 24),
                  GlassButton(label: 'Simpan', primary: true, busy: _busy, onTap: _save),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
