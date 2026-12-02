// 纯 Dart 的小工具：从 Markdown 文本里提取元信息、生成标题锚点。
//
// 这个文件不依赖 Flutter，所以同步脚本（tool/sync_docs.dart）和 app 都能用。

import 'dart:convert';

/// 一篇文档的标题、简介和核验日期。任何一项都可能取不到，所以都可空。
class DocMeta {
  const DocMeta({this.title, this.summary, this.date});

  /// 文档第一行的一级标题（不含开头的 `# `）。
  final String? title;

  /// 文档开头引用块里「覆盖：」后面的那句话。
  final String? summary;

  /// 文档里标注的核验日期，例如 2026-11-30。
  final String? date;
}

final _titlePattern = RegExp(r'^#\s+(.+?)\s*$');
final _summaryPattern = RegExp(r'^>\s*覆盖[：:]\s*(.+?)\s*$');
final _datePattern = RegExp(r'核验日期[：:]\s*(\d{4}-\d{2}-\d{2})');

/// 提取一篇文档的标题、简介、核验日期。
DocMeta extractDocMeta(String markdown) {
  String? title;
  String? summary;
  String? date;

  for (final line in _proseLines(markdown)) {
    title ??= _titlePattern.firstMatch(line)?.group(1);
    summary ??= _summaryPattern.firstMatch(line)?.group(1);
  }

  date = _datePattern.firstMatch(markdown)?.group(1);

  // 没有「覆盖：」时，退而求其次拿第一段正文当简介。
  summary ??= _firstParagraph(markdown);

  return DocMeta(title: title, summary: summary, date: date);
}

/// 逐行读取 Markdown，跳过代码块里的内容。
///
/// 代码块里也会有以 # 开头的行（例如 shell 注释），它们不是标题。
Iterable<String> _proseLines(String markdown) sync* {
  var inCodeBlock = false;
  for (final line in const LineSplitter().convert(markdown)) {
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('```') || trimmed.startsWith('~~~')) {
      inCodeBlock = !inCodeBlock;
      continue;
    }
    if (!inCodeBlock) yield line;
  }
}

String? _firstParagraph(String markdown) {
  const maxLength = 60;
  for (final line in _proseLines(markdown)) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    if (trimmed.startsWith(RegExp(r'[#>|\-`]'))) continue;
    return trimmed.length <= maxLength ? trimmed : '${trimmed.substring(0, maxLength)}…';
  }
  return null;
}

/// 把标题变成锚点（页内链接 `#` 后面那一串）。
///
/// 规则和 GitHub 一致：转小写，去掉除字母、数字、汉字、空格、连字符以外的符号，
/// 再把空格换成连字符。文档自带的目录就是按这个规则写的，必须保持一致才跳得过去。
///
/// 例：`三、App Group：自家 App 之间的共享储物柜` → `三app-group自家-app-之间的共享储物柜`
String githubAnchor(String title) {
  // 字符类里的「字母、数字、汉字」等用 \p{…} 表示，unicode: true 是启用这种写法的开关。
  final illegalChars = RegExp(r'[^\p{L}\p{M}\p{N}\p{Pc} -]', unicode: true);
  return title.toLowerCase().replaceAll(illegalChars, '').replaceAll(' ', '-');
}

/// 给一组标题生成互不重复的锚点。
///
/// 同名标题重复出现时，GitHub 会在后面加 -1、-2，这里照做。
List<String> uniqueAnchors(List<String> titles) {
  final anchorCounts = <String, int>{};
  final anchors = <String>[];
  for (final title in titles) {
    final base = githubAnchor(title);
    final duplicates = anchorCounts[base] ?? 0;
    anchorCounts[base] = duplicates + 1;
    anchors.add(duplicates == 0 ? base : '$base-$duplicates');
  }
  return anchors;
}
