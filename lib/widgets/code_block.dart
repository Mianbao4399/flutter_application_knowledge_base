import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 代码块：深一点的底色、语言标签、复制按钮，代码超宽时可以左右滑动。
class CodeBlock extends StatelessWidget {
  const CodeBlock({super.key, required this.code, this.language});

  /// 代码原文。
  final String code;

  /// 代码块开头标注的语言，例如 swift、bash；没标注时为空。
  final String? language;

  static const _monoStyle = TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: ['Consolas', 'Menlo', 'Courier New'],
    fontSize: 13.5,
    height: 1.55,
  );

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('代码已复制')));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final metaStyle = Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                Expanded(child: Text(language ?? '代码', style: metaStyle)),
                IconButton(
                  tooltip: '复制',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  onPressed: () => _copy(context),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Text(code.trimRight(), style: _monoStyle.copyWith(color: scheme.onSurface)),
          ),
        ],
      ),
    );
  }
}
