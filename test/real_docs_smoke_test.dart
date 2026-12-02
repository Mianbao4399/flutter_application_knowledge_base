// 用真实打包的 17 篇文档做冒烟测试：每一篇都能打开、目录能跳到最后一章、过程中不抛异常。
//
// 之前只用过一篇人为构造的短文档；真实文档里有几百行的宽表格和长代码块，最容易出布局问题。

import 'package:flutter_application_knowledge_base/models/doc_index.dart';
import 'package:flutter_application_knowledge_base/screens/doc_reader_screen.dart';
import 'package:flutter_application_knowledge_base/services/doc_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DocIndex index;
  late DocEntry largest;

  setUpAll(() async {
    // setUpAll 里可以直接 await 真实的文件读取；testWidgets 里不行，那里面是模拟的异步环境。
    final repository = DocRepository();
    index = await repository.loadIndex();
    var largestSize = 0;
    for (final doc in index.categories.expand((category) => category.docs)) {
      final size = (await repository.loadMarkdown(doc)).length;
      if (size > largestSize) {
        largestSize = size;
        largest = doc;
      }
    }
  });

  Future<void> openDoc(WidgetTester tester, DocEntry entry) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB))),
        // 加 key 是为了让 Flutter 把每篇文档当成新页面；否则会复用上一篇的状态。
        home: DocReaderScreen(key: ValueKey(entry.id), entry: entry, repository: DocRepository()),
      ),
    );
    // 读包内资源是真实的文件读取，要切到真实时间等它一下，再切回来渲染。
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  test('索引里至少有 4 个分类、10 篇以上文档', () {
    expect(index.categories.map((category) => category.name), containsAll(['总览', 'AI', '前端', '后端']));
    expect(index.docCount, greaterThanOrEqualTo(10));
  });

  testWidgets('每篇文档都能打开', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final doc in index.categories.expand((category) => category.docs)) {
      await openDoc(tester, doc);
      expect(tester.takeException(), isNull, reason: '${doc.path} 打开时出错');
      // 标题出现两次是正常的：顶栏一次，正文开头的标题区一次。
      expect(find.text(doc.title), findsNWidgets(2));
    }
  });

  testWidgets('最长的那篇：目录跳到最后一章', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await openDoc(tester, largest);
    await tester.tap(find.byTooltip('目录'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 20));

    final lastSection = find.descendant(of: find.byType(ListTile), matching: find.byType(Text)).last;
    final sectionTitle = tester.widget<Text>(lastSection).data!;
    await tester.tap(lastSection);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 20));
    for (var i = 0; i < 30; i++) {
      await tester.pump();
    }

    expect(tester.takeException(), isNull);
    expect(find.text(sectionTitle), findsOneWidget);
    final headingTop = tester.getTopLeft(find.text(sectionTitle)).dy;
    final appBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
    expect(headingTop - appBarBottom, lessThan(200));
  });
}
