import 'package:flutter_application_knowledge_base/sync/doc_meta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('extractDocMeta', () {
    test('从文档里取出标题、简介和核验日期', () {
      const markdown = '''
# iOS 应用沙箱与跨 App 数据共享知识体系（新手友好版）

> 覆盖：iOS 应用沙箱是什么、App 之间拿数据的全部通道
> 信息核验日期：2026-11-30，动态信息以官方页面为准。

## 一、正文

随便写点什么。
''';

      final meta = extractDocMeta(markdown);

      expect(meta.title, 'iOS 应用沙箱与跨 App 数据共享知识体系（新手友好版）');
      expect(meta.summary, 'iOS 应用沙箱是什么、App 之间拿数据的全部通道');
      expect(meta.date, '2026-11-30');
    });

    test('代码块里以 # 开头的行不会被当成标题', () {
      const markdown = '''
```bash
# 伪代码：核心循环的全貌
echo hi
```

# 真正的标题

```bash
# 还是代码
```
''';

      expect(extractDocMeta(markdown).title, '真正的标题');
    });

    test('没有「覆盖：」时用第一段正文当简介，过长的截断', () {
      final markdown = '# 标题\n\n${List.filled(30, '很长的简介').join()}\n';

      final meta = extractDocMeta(markdown);

      expect(meta.title, '标题');
      expect(meta.summary, isNot(contains('覆盖')));
      expect(meta.summary, endsWith('…'));
      expect(meta.date, isNull);
    });
  });

  group('githubAnchor', () {
    test('和 GitHub 的规则一致：小写、去符号、空格变连字符', () {
      expect(githubAnchor('0. 先用一组比喻建立全局'), '0-先用一组比喻建立全局');
      expect(githubAnchor('一、iOS 应用沙箱是什么'), '一ios-应用沙箱是什么');
      expect(githubAnchor('三、App Group：自家 App 之间的共享储物柜'), '三app-group自家-app-之间的共享储物柜');
      expect(githubAnchor('五、选型与落地全流程（SOP）'), '五选型与落地全流程sop');
      expect(githubAnchor('附录：实操入口地图'), '附录实操入口地图');
    });

    test('重名标题依次加 -1、-2', () {
      expect(uniqueAnchors(['概述', '示例', '概述', '概述']), ['概述', '示例', '概述-1', '概述-2']);
    });
  });
}
