import 'package:material_ui/material_ui.dart';

import '../models/doc_index.dart';
import '../services/doc_repository.dart';
import '../widgets/block_list.dart' show PageWidth;
import 'doc_reader_screen.dart';

/// 文档列表：某个分类下的所有文档。
class DocListScreen extends StatelessWidget {
  const DocListScreen({super.key, required this.category, required this.repository});

  final DocCategory category;
  final DocRepository repository;

  @override
  Widget build(BuildContext context) {
    final docs = category.docs;

    return Scaffold(
      appBar: AppBar(title: Text('${category.name} · ${docs.length} 篇')),
      body: PageWidth(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: docs.length,
          itemBuilder: (context, index) => _buildDocCard(context, docs[index]),
        ),
      ),
    );
  }

  Widget _buildDocCard(BuildContext context, DocEntry entry) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 8),
      // InkWell 让卡片可以点，并有水波纹反馈。
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openDoc(context, entry),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                entry.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, height: 1.5),
              ),
              if (entry.date != null) ...[
                const SizedBox(height: 10),
                Text(
                  '核验 ${entry.date}',
                  style: theme.textTheme.labelMedium?.copyWith(color: muted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openDoc(BuildContext context, DocEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => DocReaderScreen(entry: entry, repository: repository),
      ),
    );
  }
}
