import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/script.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'detail_sheet.dart';
import 'inbox_sheet.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.store});

  final HubStore store;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();
  ScriptCategory? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final items = store.scripts
        .where(
          (s) =>
              (_category == null || s.category == _category) &&
              s.matches(_search.text),
        )
        .toList();

    return PageScroll(
      onRefresh: store.refresh,
      slivers: [
        SliverContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Row(
                children: [
                  const Logo(size: 48),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('SampHub', style: titleStyle)),
                  InboxButton(store),
                ],
              ),
              const SizedBox(height: 18),
              GlassField(
                controller: _search,
                placeholder: 'Cari script',
                icon: CupertinoIcons.search,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                suffix: _search.text.isEmpty
                    ? null
                    : CupertinoButton(
                        padding: const EdgeInsets.only(right: 8),
                        onPressed: () => setState(_search.clear),
                        child: const Icon(
                          CupertinoIcons.clear_circled_solid,
                          size: 18,
                          color: AppColors.faint,
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              GlassSegments<ScriptCategory?>(
                values: const [null, ...ScriptCategory.values],
                selected: _category,
                labelOf: (c) => c?.label ?? 'Semua',
                onChanged: (c) => setState(() => _category = c),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
        if (store.loading)
          const SliverContent(
            child: Padding(
              padding: EdgeInsets.all(48),
              child: CupertinoActivityIndicator(radius: 14),
            ),
          )
        else if (store.error != null && store.scripts.isEmpty)
          SliverContent(
            child: EmptyState(
              message: store.error!,
              action: 'Coba lagi',
              onAction: store.refresh,
            ),
          )
        else if (items.isEmpty)
          SliverContent(
            child: EmptyState(
              message: store.scripts.isEmpty
                  ? 'Belum ada script'
                  : 'Tidak ditemukan',
            ),
          )
        else
          SliverList.builder(
            itemCount: items.length,
            itemBuilder: (context, i) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                  child: _ScriptCard(items[i]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ScriptCard extends StatelessWidget {
  const _ScriptCard(this.script);

  final Script script;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => showScriptDetail(context, script),
      child: Glass(
        blur: false,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (script.imageUrl != null) ...[
              ScriptPreview(script.imageUrl!),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                CategoryTag(script.category),
                const Spacer(),
                Text(formatDate(script.createdAt), style: captionStyle),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              script.title,
              style: strongStyle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (script.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                script.description,
                style: mutedStyle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
