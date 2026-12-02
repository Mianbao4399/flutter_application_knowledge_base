import 'package:flutter_application_knowledge_base/services/markdown_outline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('按顺序拆块，跳过一级标题，并列出二级标题作为目录', () {
    const source = '''
# 文档标题（新手友好版）

> 覆盖：一句话简介

## 目录

- [一、苹果](#一苹果)

## 一、苹果

| 名称 | 颜色 |
|---|---|
| 苹果 | 红色 |

### 1.1 小节

正文一段。

```bash
# 这里的井号是注释
echo hello
```

## 二、Apple Pie：甜点

最后一段。
''';

    final outline = MarkdownOutline.parse(source);

    // 去掉一级标题后：引用块、目录标题、目录列表、一级标题、表格、三级标题、段落、代码块、二级标题、段落
    expect(
      [for (final block in outline.blocks) block.tag],
      ['blockquote', 'h2', 'ul', 'h2', 'table', 'h3', 'p', 'pre', 'h2', 'p'],
    );
    expect(
      [for (final entry in outline.toc) entry.title],
      ['目录', '一、苹果', '二、Apple Pie：甜点'],
    );
    expect(outline.anchorToBlock, {'目录': 1, '一苹果': 3, '二apple-pie甜点': 8});
  });

  test('重名的二级标题也能各自定位', () {
    const source = '# 标题\n\n## 示例\n\n甲\n\n## 示例\n\n乙\n';

    final outline = MarkdownOutline.parse(source);

    expect(outline.anchorToBlock, {'示例': 0, '示例-1': 2});
  });

  test('每个顶层节点各算一块，所以块下标和渲染顺序一一对应', () {
    final source = '# 标题\n\n${['甲', '乙', '丙'].join('\n\n')}\n';

    expect(MarkdownOutline.parse(source).blocks.length, 3);
  });
}
