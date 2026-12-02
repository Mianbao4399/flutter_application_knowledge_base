/// 文档索引：`assets/docs/index.json` 在内存里的样子。
///
/// 结构是「索引 → 分类 → 文档」三层，由同步脚本生成，app 只读不写。
class DocIndex {
  const DocIndex({required this.generatedAt, required this.categories});

  factory DocIndex.fromJson(Map<String, Object?> json) => DocIndex(
    generatedAt: json['generatedAt'] == null
        ? null
        : DateTime.parse(json['generatedAt']! as String),
    categories: [
      for (final category in json['categories']! as List)
        DocCategory.fromJson(category! as Map<String, Object?>),
    ],
  );

  /// 这份索引的生成时间，用来在首页显示「更新于某天」。
  final DateTime? generatedAt;
  final List<DocCategory> categories;

  int get docCount => categories.fold(0, (sum, category) => sum + category.docs.length);

  Map<String, Object?> toJson() => {
    'generatedAt': generatedAt?.toIso8601String(),
    'categories': [for (final category in categories) category.toJson()],
  };
}

/// 一个分类，对应文档仓库里的一个子文件夹（总览 / AI / 前端 / 后端 …）。
class DocCategory {
  const DocCategory({required this.name, required this.docs});

  factory DocCategory.fromJson(Map<String, Object?> json) => DocCategory(
    name: json['name']! as String,
    docs: [for (final doc in json['docs']! as List) DocEntry.fromJson(doc! as Map<String, Object?>)],
  );

  final String name;
  final List<DocEntry> docs;

  Map<String, Object?> toJson() => {
    'name': name,
    'docs': [for (final doc in docs) doc.toJson()],
  };
}

/// 一篇文档在索引里的信息（不含正文）。
class DocEntry {
  const DocEntry({
    required this.id,
    required this.path,
    required this.file,
    required this.category,
    required this.title,
    required this.summary,
    this.date,
  });

  factory DocEntry.fromJson(Map<String, Object?> json) => DocEntry(
    id: json['id']! as String,
    path: json['path']! as String,
    file: json['file']! as String,
    category: json['category']! as String,
    title: json['title']! as String,
    summary: json['summary']! as String,
    date: json['date'] as String?,
  );

  /// 短编号，例如 d003，同时是快照文件名 d003.md。
  final String id;

  /// 正文在 app 包内的资源路径，例如 assets/docs/d003.md。
  final String path;

  /// 文档仓库里的原始文件名，方便对照回源。
  final String file;

  final String category;

  /// 显示用的标题，取自文档第一行的一级标题。
  final String title;

  /// 一句话简介，取自文档开头的「覆盖：…」。
  final String summary;

  /// 文档里标注的核验日期，例如 2026-11-30。
  final String? date;

  Map<String, Object?> toJson() => {
    'id': id,
    'path': path,
    'file': file,
    'category': category,
    'title': title,
    'summary': summary,
    'date': date,
  };
}
