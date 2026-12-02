import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/doc_repository.dart';

void main() {
  runApp(const KnowledgeBaseApp());
}

/// App 的根控件：只负责设置主题和首页。
class KnowledgeBaseApp extends StatelessWidget {
  const KnowledgeBaseApp({super.key, this.repository});

  /// 不传时默认读包内资源；测试时可以换成读内存的假仓库。
  final DocRepository? repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '技术知识库',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB))),
      // 深色主题单独配一份；themeMode 默认跟随系统设置，两套会自动切换。
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.dark,
        ),
      ),
      home: HomeScreen(repository: repository ?? DocRepository()),
    );
  }
}
