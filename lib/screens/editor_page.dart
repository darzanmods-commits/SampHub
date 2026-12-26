import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../data/device.dart';
import '../data/repository.dart';
import '../data/script.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

enum _Source {
  link('Link'),
  file('File');

  const _Source(this.label);

  final String label;
}

/// Form tambah / ubah script.
class EditorPage extends StatefulWidget {
  const EditorPage({
    super.key,
    required this.store,
    this.script,
    this.files = const AndroidFiles(),
  });

  final HubStore store;
  final Script? script;
  final DeviceFiles files;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final _title = TextEditingController(text: widget.script?.title);

  /// Lokasi file unggahan milik script yang sedang diubah.
  late final String? _uploaded = uploadedFile(widget.script?.downloadUrl ?? '')
      ?.path;
  late final _link = TextEditingController(
    text: _uploaded == null ? widget.script?.downloadUrl : null,
  );
  late _Source _source = _uploaded == null ? _Source.link : _Source.file;
  PickedFile? _file;
  PickedFile? _image;
  late String? _imageUrl = widget.script?.imageUrl;
  late final _description = TextEditingController(
    text: widget.script?.description,
  );
  late ScriptCategory _category =
      widget.script?.category ?? ScriptCategory.monetloader;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pick({bool image = false}) async {
    try {
      final file = await widget.files.pick(image: image);
      if (file == null || !mounted) return;
      setState(() => image ? _image = file : _file = file);
    } on PlatformException catch (e) {
      if (!mounted) return;
      final limit = image ? 'Foto maksimal 5 MB' : 'File maksimal 50 MB';
      showToast(
        context,
        e.code == 'too_large' ? limit : 'File tidak bisa dibuka',
      );
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    final title = _title.text.trim();
    if (title.isEmpty) return showToast(context, 'Judul wajib diisi');
    final useFile = _source == _Source.file;
    if (useFile && _file == null && _uploaded == null) {
      return showToast(context, 'Pilih file dulu');
    }
    if (!useFile && parseDownloadUrl(_link.text) == null) {
      return showToast(context, 'Link harus diawali http:// atau https://');
    }

    setState(() => _busy = true);
    try {
      await widget.store.save(
        ScriptDraft(
          title: title,
          description: _description.text.trim(),
          category: _category,
          // Tanpa file baru, tautan file lama dipertahankan.
          downloadUrl: useFile
              ? widget.script?.downloadUrl ?? ''
              : _link.text.trim(),
          imageUrl: _imageUrl,
        ),
        id: widget.script?.id,
        file: useFile ? _file : null,
        image: _image,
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
          padding: EdgeInsets.fromLTRB(
            18,
            padding.top + 12,
            18,
            padding.bottom + 24,
          ),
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
                      Text(
                        widget.script == null ? 'Script baru' : 'Ubah script',
                        style: headingStyle,
                      ),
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
                  GlassSegments<_Source>(
                    values: _Source.values,
                    selected: _source,
                    labelOf: (s) => s.label,
                    onChanged: (s) => setState(() => _source = s),
                  ),
                  const SizedBox(height: 12),
                  if (_source == _Source.link)
                    GlassField(
                      controller: _link,
                      placeholder: 'Link download',
                      icon: CupertinoIcons.link,
                      keyboardType: TextInputType.url,
                      maxLength: 2000,
                      textInputAction: TextInputAction.next,
                    )
                  else ...[
                    if (_file != null || _uploaded != null) ...[
                      Text(
                        _file != null
                            ? '${_file!.name} · ${_formatSize(_file!.size)}'
                            : _uploaded!.split('/').last,
                        style: mutedStyle,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                    ],
                    GlassButton(
                      label: _file != null || _uploaded != null
                          ? 'Ganti file'
                          : 'Pilih file',
                      icon: CupertinoIcons.doc,
                      onTap: _pick,
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_image != null || _imageUrl != null) ...[
                    if (_image != null)
                      ClipRSuperellipse(
                        borderRadius: BorderRadius.circular(18),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Image.file(
                            File(_image!.path),
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    else
                      ScriptPreview(_imageUrl!),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: GlassButton(
                          label: _image != null || _imageUrl != null
                              ? 'Ganti foto'
                              : 'Foto preview',
                          icon: CupertinoIcons.photo,
                          onTap: () => _pick(image: true),
                        ),
                      ),
                      if (_image != null || _imageUrl != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: GlassButton(
                            label: 'Hapus foto',
                            icon: CupertinoIcons.trash,
                            onTap: () => setState(() {
                              _image = null;
                              _imageUrl = null;
                            }),
                          ),
                        ),
                      ],
                    ],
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
                  GlassButton(
                    label: 'Simpan',
                    primary: true,
                    busy: _busy,
                    onTap: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _formatSize(int bytes) => bytes < 1024 * 1024
    ? '${(bytes / 1024).ceil()} KB'
    : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
