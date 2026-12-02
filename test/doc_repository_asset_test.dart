// 检查真实打包进来的文档快照：索引能读、每篇正文都在。
//
// 如果忘了跑同步脚本、或 pubspec 里漏写了 assets，这个测试会失败。

import 'package:flutter_application_knowledge_base/services/doc_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 读包内资源需要先初始化 Flutter 的运行环境。
  TestWidgetsFlutterBinding.ensureInitialized();

  test('index.json 已打包，且索引里每篇文档的正文都能读到', () async {
    final repository = DocRepository();

    final index = await repository.loadIndex();
    expect(index.categories, isNotEmpty);

    for (final category in index.categories) {
      for (final doc in category.docs) {
        final markdown = await repository.loadMarkdown(doc);
        expect(markdown, startsWith('# '), reason: '${doc.path} 不是以一级标题开头的');
        if (doc.date != null) {
          expect(markdown, contains(doc.date!), reason: '${doc.path} 里找不到核验日期');
        }
      }
    }
  });
}
