import 'dart:convert';

import 'package:flutter_application_knowledge_base/sync/doc_meta.dart';
import 'package:markdown/markdown.dart' as md;

/// 目录里的一条：某个二级标题，以及它在文档里排第几块。
class TocEntry {
  const TocEntry({required this.blockIndex, required this.title, required this.anchor});

  /// 这个标题是文档的第几块（从 0 数）。
  final int blockIndex;

  /// 标题文字，例如「七、高频速查表」。
  final String title;

  /// 标题对应的锚点，例如 `七高频速查表`。
  final String anchor;

  @override
  String toString() => 'TocEntry($blockIndex, $title, #$anchor)';
}

/// 一篇文档的「结构」：拆成了哪些块、目录是什么、锚点对应哪一块。
///
/// 只做解析、不碰界面，所以任何主题下解析结果都一样，一篇文档只需要解析一次。
class MarkdownOutline {
  const MarkdownOutline({required this.blocks, required this.toc, required this.anchorToBlock});

  /// 文档按顺序拆成的顶层块：一个段落、一张表格、一个列表、一个代码块……各算一块。
  ///
  /// 文档第一行的一级标题不算，因为 app 顶栏已经显示了标题。
  final List<md.Element> blocks;

  /// 目录：所有二级标题。
  final List<TocEntry> toc;

  /// 锚点 → 块下标。点文档里的页内链接（如 `#七高频速查表`）时靠它找到目标。
  final Map<String, int> anchorToBlock;

  /// 把 Markdown 原文解析成块和目录。
  static MarkdownOutline parse(String source) {
    final document = md.Document(extensionSet: md.ExtensionSet.gitHubFlavored, encodeHtml: false);
    final nodes = document.parseLines(const LineSplitter().convert(source));

    // 只保留元素节点。孤零零的文本节点渲染库会忽略，留着会让下标对不上。
    final blocks = [
      for (final node in nodes)
        if (node is md.Element) node,
    ];
    if (blocks.isNotEmpty && blocks.first.tag == 'h1') blocks.removeAt(0);

    // 目录取所有二级标题，锚点规则和 GitHub 保持一致。
    final toc = <TocEntry>[];
    final titles = <String>[];
    final headingBlocks = <int>[];
    for (var i = 0; i < blocks.length; i++) {
      if (blocks[i].tag != 'h2') continue;
      headingBlocks.add(i);
      titles.add(blocks[i].textContent.trim());
    }
    final anchors = uniqueAnchors(titles);
    final anchorToBlock = <String, int>{};
    for (var i = 0; i < headingBlocks.length; i++) {
      toc.add(TocEntry(blockIndex: headingBlocks[i], title: titles[i], anchor: anchors[i]));
      anchorToBlock[anchors[i]] = headingBlocks[i];
    }

    return MarkdownOutline(blocks: blocks, toc: toc, anchorToBlock: anchorToBlock);
  }
}
