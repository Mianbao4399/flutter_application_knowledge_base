import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_application_knowledge_base/services/markdown_outline.dart';
import 'package:flutter_application_knowledge_base/widgets/code_block.dart';
import 'package:flutter_application_knowledge_base/widgets/markdown_style.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

/// 点击 Markdown 里某个链接时的回调，参数是链接地址（页内链接以 # 开头）。
typedef LinkTapHandler = void Function(String href);

/// 一篇文档渲染出来的结果：每个顶层块对应一个控件，顺序和 [MarkdownOutline.blocks] 一致。
///
/// 用完要调 [dispose]，释放链接上的点击手势。
class MarkdownBlocks {
  MarkdownBlocks._(this.widgets, this._recognizers);

  /// 第 i 个控件就是第 i 个块的界面。控件只是“描述”，真正变成界面要等它被摆到屏幕上。
  final List<Widget> widgets;
  final List<TapGestureRecognizer> _recognizers;

  int get length => widgets.length;

  /// 按当前主题，把文档的每个块变成控件。
  ///
  /// 需要传 [context] 是因为要从里面读主题；主题一变（比如切到深色模式），需要重新生成。
  factory MarkdownBlocks.build(
    BuildContext context,
    MarkdownOutline outline, {
    required LinkTapHandler onLinkTap,
  }) {
    final delegate = _LinkDelegate(context, onLinkTap);
    final builder = MarkdownBuilder(
      delegate: delegate,
      selectable: false,
      styleSheet: buildMarkdownStyle(context),
      imageDirectory: null,
      imageBuilder: null,
      checkboxBuilder: null,
      bulletBuilder: null,
      builders: const {},
      paddingBuilders: const {},
      listItemCrossAxisAlignment: MarkdownListItemCrossAxisAlignment.baseline,
    );

    final widgets = <Widget>[];
    for (final node in outline.blocks) {
      // 顶层代码块换成我们自己的样式（带复制按钮）。缩进在列表里的代码块仍交给渲染库。
      if (node.tag == 'pre') {
        final code = node.textContent.trimRight();
        widgets.add(CodeBlock(code: code, language: _languageOf(node)));
        continue;
      }
      // 一次只交给渲染库一个块，这样“块下标”和“控件下标”才能一一对应。
      final built = builder.build([node]);
      widgets.add(
        built.length == 1 ? built.single : Column(mainAxisSize: MainAxisSize.min, children: built),
      );
    }
    return MarkdownBlocks._(widgets, delegate.recognizers);
  }

  /// 取出 ``` 后面标注的语言。
  static String? _languageOf(md.Element pre) {
    for (final child in pre.children ?? const <md.Node>[]) {
      if (child is md.Element) {
        final className = child.attributes['class'] ?? '';
        if (className.startsWith('language-')) return className.substring('language-'.length);
      }
    }
    return null;
  }

  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }
}

/// 渲染库每遇到一个链接就会调用 [createLink] 要一个“点击手势”，由我们负责创建和记录。
class _LinkDelegate implements MarkdownBuilderDelegate {
  _LinkDelegate(this.context, this._onLinkTap);

  /// 渲染库要求提供：它自定义元素时可能要用的上下文。
  @override
  final BuildContext context;

  final LinkTapHandler _onLinkTap;
  final List<TapGestureRecognizer> recognizers = [];

  @override
  GestureRecognizer createLink(String text, String? href, String title) {
    final recognizer = TapGestureRecognizer()..onTap = () => _onLinkTap(href ?? '');
    recognizers.add(recognizer);
    return recognizer;
  }

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) =>
      TextSpan(style: styleSheet.code, text: code);
}
