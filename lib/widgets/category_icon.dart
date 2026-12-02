import 'package:material_ui/material_ui.dart';

/// 每个分类固定的图标和颜色；文档仓库新增分类时，会退回到默认样式。
const Map<String, ({IconData icon, Color color})> _categoryLooks = {
  '总览': (icon: Icons.map_outlined, color: Color(0xFFB7791F)),
  'AI': (icon: Icons.auto_awesome_outlined, color: Color(0xFF7C4DFF)),
  '前端': (icon: Icons.phone_iphone, color: Color(0xFF1E6FFF)),
  '后端': (icon: Icons.dns_outlined, color: Color(0xFF00897B)),
};

/// 分类的圆形图标：首页和阅读页共用，颜色一样就能一眼认出是同一类。
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({super.key, required this.category, this.size = 40});

  final String category;

  /// 圆形背景的边长。
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallbackColor = Theme.of(context).colorScheme.primary;
    final look = _categoryLooks[category] ?? (icon: Icons.folder_outlined, color: fallbackColor);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: look.color.withValues(alpha: 0.14), shape: BoxShape.circle),
      child: Icon(look.icon, size: size * 0.55, color: look.color),
    );
  }
}
