import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/doc_index.dart';
import '../services/doc_repository.dart';
import '../services/markdown_outline.dart';
import '../widgets/block_list.dart';
import '../widgets/category_icon.dart';
import '../widgets/markdown_blocks.dart';

/// 阅读页：显示一篇文档的全文。
class DocReaderScreen extends StatefulWidget {
  const DocReaderScreen({super.key, required this.entry, required this.repository});

  final DocEntry entry;
  final DocRepository repository;

  @override
  State<DocReaderScreen> createState() => _DocReaderScreenState();
}

class _DocReaderScreenState extends State<DocReaderScreen> {
  /// 读正文的请求只发一次（原因同首页）。
  late final Future<String> _markdown = widget.repository.loadMarkdown(widget.entry);

  final ScrollController _scrollController = ScrollController();

  /// 下面几个缓存字段都是为了“同一段文字、同一个主题不重复解析”。
  MarkdownOutline? _outline;
  MarkdownBlocks? _blocks;
  BlockScroller? _scroller;
  List<Widget> _items = const [];
  String? _parsedSource;
  ThemeData? _builtTheme;
  TextScaler? _builtTextScaler;

  @override
  void dispose() {
    _blocks?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _markdown,
      builder: (context, snapshot) {
        final title = Text(
          widget.entry.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        );

        if (snapshot.hasError) {
          return Scaffold(appBar: AppBar(title: title), body: const Center(child: Text('文档加载失败')));
        }
        if (!snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: title),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        // 整个页面（包括顶栏）都放在正文就绪之后再建，目录按钮才不会是禁用状态。
        final items = _prepare(context, snapshot.data!);
        final scroller = _scroller!;

        // 懒加载列表：只渲染屏幕附近的块，长文档打开也很快。
        return Scaffold(
          appBar: AppBar(
            title: title,
            actions: [
              IconButton(tooltip: '目录', onPressed: _showToc, icon: const Icon(Icons.toc)),
            ],
          ),
          body: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            itemCount: items.length,
            itemBuilder: (context, index) => TrackedBlock(
              index: index,
              scroller: scroller,
              child: PageWidth(
                maxWidth: 840,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: items[index],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 解析文档并生成控件，结果缓存在成员变量里；返回“要显示的全部项”。
  List<Widget> _prepare(BuildContext context, String source) {
    final theme = Theme.of(context);
    final textScaler = MediaQuery.textScalerOf(context);

    // 第一次拿到正文：只解析结构，和主题无关。
    if (!identical(_parsedSource, source)) {
      _parsedSource = source;
      _outline = MarkdownOutline.parse(source);
      _scroller = BlockScroller(
        controller: _scrollController,
        blockCount: _outline!.blocks.length + 1, // 多出的一项是开头的标题区
      );
      _builtTheme = null; // 让下面重新生成控件
    }

    // 主题或字号变了（例如切到深色模式）：按新主题重新生成控件。
    if (!identical(_builtTheme, theme) || _builtTextScaler != textScaler) {
      _builtTheme = theme;
      _builtTextScaler = textScaler;
      _blocks?.dispose();
      _blocks = MarkdownBlocks.build(context, _outline!, onLinkTap: _onLinkTap);
      _items = [_buildHeader(context), ..._blocks!.widgets];
    }
    return _items;
  }

  /// 文档开头的标题区：完整标题 + 分类 + 核验日期。
  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final meta = [
      widget.entry.category,
      if (widget.entry.date != null) '核验 ${widget.entry.date}',
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.entry.title,
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            CategoryIcon(category: widget.entry.category, size: 22),
            const SizedBox(width: 8),
            Text(meta, style: theme.textTheme.labelLarge?.copyWith(color: muted)),
          ],
        ),
      ],
    );
  }

  /// 点了 Markdown 里的链接。
  Future<void> _onLinkTap(String href) async {
    // 页内链接（以 # 开头）：滚动到对应标题。
    if (href.startsWith('#')) {
      final anchor = Uri.decodeComponent(href.substring(1));
      final blockIndex = _outline!.anchorToBlock[anchor];
      if (blockIndex != null) await _scrollToBlock(blockIndex);
      return;
    }

    // 其他链接：交给系统浏览器打开。
    final uri = Uri.tryParse(href);
    if (uri == null || !uri.hasScheme) return;
    final messenger = ScaffoldMessenger.of(context); // await 之前先取好，避免用到失效的 context
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text('无法打开链接：$href')));
    }
  }

  /// 弹出目录，点某一项就滚过去。
  Future<void> _showToc() async {
    final toc = _outline!.toc;
    final blockIndex = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.6,
          child: ListView.builder(
            itemCount: toc.length,
            itemBuilder: (context, index) => ListTile(
              title: Text(toc[index].title),
              onTap: () => Navigator.of(context).pop(toc[index].blockIndex),
            ),
          ),
        ),
      ),
    );
    if (blockIndex != null) await _scrollToBlock(blockIndex);
  }

  Future<void> _scrollToBlock(int blockIndex) async {
    // 列表第 0 项是标题区，所以 Markdown 的第 N 块在列表里是第 N+1 项。
    await _scroller!.scrollTo(blockIndex + 1);
  }
}
