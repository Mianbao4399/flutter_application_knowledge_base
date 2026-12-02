import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// 把屏幕两边留白、内容居中：手机上等于全宽，平板和电脑上不会把一行字拉得太长。
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child, this.maxWidth = 760});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
    );
  }
}

/// 一个“块”在屏幕上对应的包裹层，只做一件事：告诉 [BlockScroller]「第几块现在被渲染出来了”。
class TrackedBlock extends StatefulWidget {
  const TrackedBlock({
    super.key,
    required this.index,
    required this.scroller,
    required this.child,
  });

  final int index;
  final BlockScroller scroller;
  final Widget child;

  @override
  State<TrackedBlock> createState() => _TrackedBlockState();
}

class _TrackedBlockState extends State<TrackedBlock> {
  @override
  Widget build(BuildContext context) {
    widget.scroller._built[widget.index] = context;
    return widget.child;
  }

  @override
  void dispose() {
    final scroller = widget.scroller;
    if (identical(scroller._built[widget.index], context)) {
      scroller._built.remove(widget.index);
    }
    super.dispose();
  }
}

/// 负责把懒加载列表滚动到指定的那一块。
///
/// 懒加载列表只渲染屏幕附近的块，远处的块还不存在，也就没法直接定位。
/// 所以做法是：先按“已渲染块的平均高度”估一个位置跳过去，等一帧让新位置的块渲染出来，
/// 再看目标到了没有，没到就再估一次。通常两三次就能命中。
class BlockScroller {
  BlockScroller({required this.controller, required this.blockCount});

  final ScrollController controller;

  /// 列表的总块数。
  final int blockCount;

  /// 正在被渲染的块：下标 → 它的 BuildContext。
  final Map<int, BuildContext> _built = {};

  /// 滚动到第 [index] 块，并让它停在屏幕顶部。
  Future<void> scrollTo(int index) async {
    if (!controller.hasClients) return;

    for (var attempt = 0; attempt < 24; attempt++) {
      final blockContext = _built[index];
      if (blockContext != null && blockContext.mounted) {
        await Scrollable.ensureVisible(blockContext, alignment: 0);
        return;
      }
      _jumpToEstimate(index);
      await SchedulerBinding.instance.endOfFrame;
    }
  }

  /// 按已渲染块的平均高度，估算第 [index] 块的滚动位置，并直接跳过去。
  void _jumpToEstimate(int index) {
    final built = [..._built.keys]..sort();
    if (built.isEmpty) return;

    final position = controller.position;
    final first = _distanceFromViewportTop(_built[built.first]!);
    final last = _distanceFromViewportTop(_built[built.last]!);

    double estimate;
    if (built.length < 2 || first == null || last == null) {
      // 可参照的块太少，只能按比例粗估。
      estimate = position.maxScrollExtent * index / blockCount;
    } else {
      // 把“相对视口的距离”换算成“相对文档顶部的距离”。
      final top = position.pixels + first;
      final bottom = position.pixels + last;
      final averageHeight = (bottom - top) / (built.last - built.first);
      if (index < built.first) {
        estimate = top - averageHeight * (built.first - index);
      } else if (index > built.last) {
        estimate = bottom + averageHeight * (index - built.last);
      } else {
        estimate = top + averageHeight * (index - built.first);
      }
    }

    position.jumpTo(
      estimate.clamp(position.minScrollExtent, position.maxScrollExtent).toDouble(),
    );
  }

  /// 某块顶部离滚动区域顶部有多远；块已被移除时返回 null。
  double? _distanceFromViewportTop(BuildContext context) {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return null;
    final viewport = RenderAbstractViewport.maybeOf(renderObject);
    if (viewport == null) return null;
    return renderObject.localToGlobal(Offset.zero, ancestor: viewport).dy;
  }
}
