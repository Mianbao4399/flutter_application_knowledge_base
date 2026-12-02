// 界面流程测试：首页 → 文档列表 → 阅读页 → 目录跳转 / 页内链接跳转 / 复制代码。
//
// 测试里不读包内资源，而是给 app 一个“从内存读”的假仓库，这样测试不依赖真实文档内容。

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_application_knowledge_base/main.dart';
import 'package:flutter_application_knowledge_base/models/doc_index.dart';
import 'package:flutter_application_knowledge_base/services/doc_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String _paragraph(int n) => '这是第 $n 段，用来把后面的内容顶到屏幕外面。';

/// 一篇足够长的文档：中间塞了 60 段，让后面的章节一开始不会被渲染。
final String _markdown = '''
# 测试文档（新手友好版）

> 覆盖：用来测试阅读页的示例文档
> 信息核验日期：2026-12-02

## 目录

- [一、苹果](#一苹果)
- [二、香蕉](#二香蕉)

## 一、苹果

${[for (var i = 1; i <= 60; i++) _paragraph(i)].join('\n\n')}

## 二、香蕉

| 概念 | 说明 |
|---|---|
| 香蕉 | 一种水果 |

```bash
# 这是代码块里的注释
echo hello
```

[外链](https://example.com)

${[for (var i = 61; i <= 120; i++) _paragraph(i)].join('\n\n')}
''';

final DocIndex _index = DocIndex(
  generatedAt: DateTime(2026, 12, 2),
  categories: [
    DocCategory(name: '前端', docs: [
      DocEntry(
        id: 'd001',
        path: 'assets/docs/d001.md',
        file: '测试文档.md',
        category: '前端',
        title: '测试文档（新手友好版）',
        summary: '用来测试阅读页的示例文档',
        date: '2026-12-02',
      ),
    ]),
  ],
);

DocRepository _fakeRepository() {
  final files = {
    DocRepository.indexPath: jsonEncode(_index.toJson()),
    'assets/docs/d001.md': _markdown,
  };
  return DocRepository(loadText: (path) async => files[path]!);
}

/// 把窗口设成手机大小，测完自动还原。
void _usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// 进入阅读页：首页 → 点分类 → 点文档。
Future<void> _openReader(WidgetTester tester) async {
  await tester.pumpWidget(KnowledgeBaseApp(repository: _fakeRepository()));
  await tester.pumpAndSettle();

  await tester.tap(find.text('前端'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('测试文档（新手友好版）'));
  await tester.pumpAndSettle();
}

/// 等目录跳转完成：它一帧逼近一步，全部走完约需 24 帧。
Future<void> _pumpUntilScrolled(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump();
  }
}

/// 取某个文字的顶端离滚动区域顶部有多远。
double _distanceBelowAppBar(WidgetTester tester, Finder finder) {
  return tester.getTopLeft(finder).dy - tester.getBottomLeft(find.byType(AppBar)).dy;
}

void main() {
  testWidgets('首页按分类列出文档，并显示总数和更新日期', (tester) async {
    _usePhoneSize(tester);
    await tester.pumpWidget(KnowledgeBaseApp(repository: _fakeRepository()));
    await tester.pumpAndSettle();

    expect(find.text('技术知识库'), findsOneWidget);
    expect(find.text('共 1 篇文档 · 更新于 2026-12-02'), findsOneWidget);
    expect(find.text('1 篇文档'), findsOneWidget);
  });

  testWidgets('阅读页只渲染屏幕附近的块', (tester) async {
    _usePhoneSize(tester);
    await _openReader(tester);

    expect(find.text('目录'), findsOneWidget);
    expect(find.text(_paragraph(1).trim()), findsOneWidget);
    expect(find.text(_paragraph(60).trim()), findsNothing);
  });

  testWidgets('点文档自带的页内链接，滚动到对应标题', (tester) async {
    _usePhoneSize(tester);
    await _openReader(tester);

    await tester.tap(find.text('二、香蕉'));
    await _pumpUntilScrolled(tester);

    // 目标标题停在了顶部附近，而开头的段落已经被回收（说明列表确实是懒加载的）。
    expect(_distanceBelowAppBar(tester, find.text('二、香蕉')), inInclusiveRange(0, 60));
    expect(find.text(_paragraph(1).trim()), findsNothing);
    expect(find.textContaining('echo hello'), findsOneWidget);
  });

  testWidgets('点目录按钮，从底部目录跳到某一章', (tester) async {
    _usePhoneSize(tester);
    await _openReader(tester);

    await tester.tap(find.byTooltip('目录'));
    await tester.pumpAndSettle();
    final sheetItem = find.descendant(of: find.byType(ListTile), matching: find.text('一、苹果'));
    expect(sheetItem, findsOneWidget);

    await tester.tap(
      find.descendant(of: find.byType(ListTile), matching: find.text('二、香蕉')),
    );
    await tester.pumpAndSettle();
    await _pumpUntilScrolled(tester);

    expect(_distanceBelowAppBar(tester, find.text('二、香蕉')), inInclusiveRange(0, 60));
  });

  testWidgets('点复制按钮，代码进入剪贴板并给出提示', (tester) async {
    _usePhoneSize(tester);
    String? clipboardText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') {
        clipboardText = (call.arguments as Map<Object?, Object?>)['text']! as String;
      }
      return null;
    });
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await _openReader(tester);
    await tester.tap(find.text('二、香蕉'));
    await _pumpUntilScrolled(tester);

    await tester.tap(find.byTooltip('复制'));
    await tester.pump();

    expect(clipboardText, '# 这是代码块里的注释\necho hello');
    expect(find.text('代码已复制'), findsOneWidget);
  });
}
