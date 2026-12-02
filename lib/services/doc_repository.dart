import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_application_knowledge_base/models/doc_index.dart';

/// 文档仓库：app 里所有读文档的操作都从这里走。
///
/// 同步脚本把文档拷进了 assets/docs/，运行时通过 [rootBundle]（读取包内资源的入口）取出来。
/// 测试时可以换成从内存读，见 [loadText]。
class DocRepository {
  DocRepository({Future<String> Function(String path)? loadText})
    : _loadText = loadText ?? rootBundle.loadString;

  final Future<String> Function(String path) _loadText;

  static const String indexPath = 'assets/docs/index.json';

  /// 读取索引：有哪些分类、每个分类下有哪些文档。
  Future<DocIndex> loadIndex() async =>
      DocIndex.fromJson(jsonDecode(await _loadText(indexPath)) as Map<String, Object?>);

  /// 读取一篇文档的 Markdown 原文。
  Future<String> loadMarkdown(DocEntry entry) => _loadText(entry.path);
}
