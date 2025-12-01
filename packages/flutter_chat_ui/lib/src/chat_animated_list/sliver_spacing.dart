import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../../flutter_chat_ui.dart';
import '../utils/keyboard_mixin.dart';

/// A sliver widget that creates vertical spacing at the end of a chat list.
///
/// This widget is primarily used to account for the height of the composer,
/// optional bottom padding, and the keyboard (when visible).
/// It consumes [ComposerHeightNotifier] to dynamically adjust its spacing
/// based on the composer's height and uses [KeyboardMixin] to react to
/// keyboard visibility changes.
///
/// If an [ExternalSpacingNotifier] is provided via Provider in the ancestor tree,
/// it will be used instead of [ComposerHeightNotifier]. This allows external control
/// of the bottom spacing (e.g., for custom input panels like emoji or more panels).
/// When using ExternalSpacingNotifier, the internal KeyboardMixin is disabled to
/// avoid conflicts with external keyboard height management.
class SliverSpacing extends StatefulWidget {
  /// Optional padding to add below the composer area.
  final double? bottomPadding;

  /// Whether to automatically account for the bottom safe area (notch, home indicator).
  /// Defaults to true if not specified, but behavior depends on how it's used in parent.
  final bool? handleSafeArea;

  /// Callback function invoked when the detected keyboard height changes.
  ///
  /// The reported `height` is the adjusted keyboard height, considering the
  /// initial safe area.
  /// Note: This callback is NOT invoked when using ExternalSpacingNotifier.
  final void Function(double height)? onKeyboardHeightChanged;

  /// Creates a [SliverSpacing] widget.
  const SliverSpacing({
    super.key,
    this.bottomPadding,
    this.handleSafeArea,
    this.onKeyboardHeightChanged,
  });

  @override
  State<SliverSpacing> createState() => _SliverSpacingState();
}

class _SliverSpacingState extends State<SliverSpacing>
    with WidgetsBindingObserver, KeyboardMixin {
  bool _useExternalNotifier = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // 检测是否有 ExternalSpacingNotifier
    final wasUsingExternal = _useExternalNotifier;
    try {
      final notifier =
          Provider.of<ExternalSpacingNotifier>(context, listen: false);
      _useExternalNotifier = true;
      debugPrint(
        '[SliverSpacing] didChangeDependencies: Found ExternalSpacingNotifier (height=${notifier.height}), _useExternalNotifier=$_useExternalNotifier',
      );
    } catch (e) {
      _useExternalNotifier = false;
      debugPrint(
        '[SliverSpacing] didChangeDependencies: No ExternalSpacingNotifier found (error: $e), _useExternalNotifier=$_useExternalNotifier',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final safeArea = MediaQuery.of(context).padding.bottom;

    // 如果提供了 ExternalSpacingNotifier, 优先使用
    // 完全依赖外部传入的高度，不使用内部键盘监听
    if (_useExternalNotifier) {
      return Consumer<ExternalSpacingNotifier>(
        builder: (context, notifier, child) {
          final totalHeight = notifier.height +
              (widget.bottomPadding ?? 0) +
              (widget.handleSafeArea == true ? safeArea : 0);

          debugPrint(
            '[SliverSpacing] Consumer rebuild: notifier.height=${notifier.height}, '
            'bottomPadding=${widget.bottomPadding}, safeArea=$safeArea, '
            'totalHeight=$totalHeight, delta=${notifier.heightDelta}',
          );

          // 当高度增加时，在下一帧触发滚动调整
          // 使用 addPostFrameCallback 避免在 build 中直接修改状态
          if (notifier.heightDelta > 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              widget.onKeyboardHeightChanged?.call(notifier.heightDelta);
            });
          }

          // 使用 SliverToBoxAdapter + SizedBox 作为底部间距
          // 这会在滚动列表末尾添加一个固定高度的空间
          return SliverToBoxAdapter(
            child: SizedBox(height: totalHeight),
          );
        },
      );
    }

    // 否则使用默认的 ComposerHeightNotifier + KeyboardMixin
    return Consumer<ComposerHeightNotifier>(
      builder: (context, heightNotifier, child) {
        return SliverPadding(
          padding: EdgeInsets.only(
            bottom:
                heightNotifier.height +
                (widget.bottomPadding ?? 0) +
                (widget.handleSafeArea == true ? safeArea : 0),
          ),
        );
      },
    );
  }

  @override
  void onKeyboardHeightChanged(double height) {
    // 使用 ExternalSpacingNotifier 时，禁用内部键盘监听回调
    // 完全由外部控制高度
    if (_useExternalNotifier) {
      return;
    }
    widget.onKeyboardHeightChanged?.call(height);
  }
}

/// 自定义固定高度 Sliver
///
/// 使用自定义 RenderSliver 来确保高度变化能正确触发布局更新
class _SliverFixedExtent extends SingleChildRenderObjectWidget {
  final double height;

  const _SliverFixedExtent({required this.height}) : super(child: null);

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderSliverFixedExtent(height: height);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliverFixedExtent renderObject,
  ) {
    if (renderObject.height != height) {
      renderObject.height = height;
    }
  }
}

/// 自定义 RenderSliver 实现固定高度
class _RenderSliverFixedExtent extends RenderSliver {
  double _height;

  _RenderSliverFixedExtent({required double height}) : _height = height;

  double get height => _height;
  set height(double value) {
    if (_height != value) {
      _height = value;
      markNeedsLayout();
    }
  }

  @override
  void performLayout() {
    final paintExtent = min(_height, constraints.remainingPaintExtent);
    geometry = SliverGeometry(
      scrollExtent: _height,
      paintExtent: paintExtent,
      maxPaintExtent: _height,
    );
  }
}
