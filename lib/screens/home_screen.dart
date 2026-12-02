import 'package:material_ui/material_ui.dart';

import '../models/doc_index.dart';
import '../services/doc_repository.dart';
import '../widgets/block_list.dart' show PageWidth;
import '../widgets/category_icon.dart';
import 'doc_list_screen.dart';

/// 首页：按分类列出所有文档。
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository});

  final DocRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// 读索引的请求只发一次。
  ///
  /// 如果把 `repository.loadIndex()` 直接写在 build 里，界面每重建一次就会重新读一遍，
  /// 列表会闪一下加载圈（例如切换深色模式时）。
  late final Future<DocIndex> _index = widget.repository.loadIndex();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('技术知识库')),
      body: PageWidth(
        child: FutureBuilder<DocIndex>(
          future: _index,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('索引加载失败'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildCategoryList(context, snapshot.data!);
          },
        ),
      ),
    );
  }

  Widget _buildCategoryList(BuildContext context, DocIndex index) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final updated = index.generatedAt?.toLocal();
    final updatedText = updated == null
        ? ''
        : ' · 更新于 ${updated.year}-${_twoDigits(updated.month)}-${_twoDigits(updated.day)}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: Text(
            '共 ${index.docCount} 篇文档$updatedText',
            style: TextStyle(color: muted),
          ),
        ),
        for (final category in index.categories) _buildCategoryCard(context, category),
      ],
    );
  }

  Widget _buildCategoryCard(BuildContext context, DocCategory category) {
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CategoryIcon(category: category.name),
        title: Text(category.name),
        subtitle: Text('${category.docs.length} 篇文档'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _openCategory(category),
      ),
    );
  }

  void _openCategory(DocCategory category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            DocListScreen(category: category, repository: widget.repository),
      ),
    );
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
