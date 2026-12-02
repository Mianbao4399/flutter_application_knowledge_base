import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

/// Markdown 每种元素（正文、标题、表格、代码块……）长什么样，都由这张样式表决定。
///
/// flutter_markdown_plus 自带的 `MarkdownStyleSheet.fromTheme` 只认旧版 Material 主题，
/// 而新版 Flutter 的 Material 组件拆到了 material_ui 包里，两边类型不通，
/// 所以这里手动把当前主题的颜色、字号填进去。深色模式也随之自动生效。
MarkdownStyleSheet buildMarkdownStyle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final divider = BorderSide(color: scheme.outlineVariant);

  final body = TextStyle(fontSize: 16, height: 1.65, color: scheme.onSurface);
  final bold = const TextStyle(fontWeight: FontWeight.w600);
  final muted = TextStyle(color: scheme.onSurfaceVariant);

  return MarkdownStyleSheet(
    a: TextStyle(color: scheme.primary),
    p: body,
    pPadding: EdgeInsets.zero,
    code: body.copyWith(
      backgroundColor: scheme.surfaceContainerHighest,
      fontFamily: 'monospace',
      fontSize: 14,
    ),
    h1: bold.copyWith(fontSize: 26, height: 1.3),
    h1Padding: EdgeInsets.zero,
    h2: bold.copyWith(fontSize: 22, height: 1.35, color: scheme.onSurface),
    h2Padding: const EdgeInsets.only(top: 8),
    h3: bold.copyWith(fontSize: 18, height: 1.4, color: scheme.onSurface),
    h3Padding: const EdgeInsets.only(top: 4),
    h4: bold.copyWith(fontSize: 16.5, height: 1.4, color: scheme.onSurface),
    h4Padding: EdgeInsets.zero,
    h5: bold.copyWith(fontSize: 16, height: 1.4, color: scheme.onSurface),
    h5Padding: EdgeInsets.zero,
    h6: muted.copyWith(fontSize: 15, fontWeight: FontWeight.w600, height: 1.4),
    h6Padding: EdgeInsets.zero,
    em: const TextStyle(fontStyle: FontStyle.italic),
    strong: const TextStyle(fontWeight: FontWeight.w700),
    del: const TextStyle(decoration: TextDecoration.lineThrough),
    blockquote: body.copyWith(fontSize: 14.5, height: 1.6),
    img: body,
    checkbox: body,
    blockSpacing: 12,
    listIndent: 24,
    listBullet: body,
    listBulletPadding: const EdgeInsets.only(right: 4),
    tableHead: bold.copyWith(fontSize: 14, height: 1.45, color: scheme.onSurface),
    tableBody: TextStyle(fontSize: 14, height: 1.45, color: scheme.onSurface),
    tableHeadAlign: TextAlign.left,
    tablePadding: EdgeInsets.zero,
    tableBorder: TableBorder.all(color: scheme.outlineVariant),
    // 列宽按内容撑开，表格超出屏幕宽度时可以左右滑动。
    tableColumnWidth: const IntrinsicColumnWidth(),
    tableScrollbarThumbVisibility: false,
    tableCellsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    tableCellsDecoration: const BoxDecoration(),
    tableHeadCellsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    tableHeadCellsDecoration: BoxDecoration(color: scheme.surfaceContainerHigh),
    blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    blockquoteDecoration: BoxDecoration(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(8),
      border: Border(left: BorderSide(color: scheme.primary, width: 3)),
    ),
    codeblockPadding: const EdgeInsets.all(12),
    codeblockDecoration: BoxDecoration(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
    ),
    horizontalRuleDecoration: BoxDecoration(border: Border(top: divider)),
    textScaler: MediaQuery.textScalerOf(context),
  );
}
