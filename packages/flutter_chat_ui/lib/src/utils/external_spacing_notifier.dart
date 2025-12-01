import 'package:flutter/widgets.dart';

/// 外部间距通知器
///
/// 用于从外部控制聊天列表底部的间距高度。
/// 可以在 Chat 外层通过 ChangeNotifierProvider 提供,
/// SliverSpacing 会自动检测并使用。
///
/// 使用此通知器时，SliverSpacing 会禁用内部的 KeyboardMixin,
/// 完全依赖外部传入的高度值。
///
/// 典型用法:
/// ```dart
/// ChangeNotifierProvider(
///   create: (_) => ExternalSpacingNotifier(),
///   child: Chat(
///     // ...
///     composerBuilder: (_) => Builder(
///       builder: (context) => MyCustomInput(
///         onHeightChanged: (height) {
///           context.read<ExternalSpacingNotifier>().updateHeight(height);
///         },
///       ),
///     ),
///   ),
/// ),
/// ```
class ExternalSpacingNotifier extends ChangeNotifier {
  double _height = 0;

  /// 高度增量 (用于滚动调整)
  double _heightDelta = 0;

  /// 当前间距高度
  double get height => _height;

  /// 高度增量 (正值表示高度增加，负值表示高度减少)
  double get heightDelta => _heightDelta;

  /// 更新间距高度
  ///
  /// 当输入区域(输入栏 + 键盘/面板)高度变化时调用。
  /// 高度应该是最终的固定值，不要在动画过程中频繁调用。
  void updateHeight(double height) {
    if (_height != height) {
      debugPrint('[ExternalSpacingNotifier] updateHeight: $_height -> $height');
      _heightDelta = height - _height;
      _height = height;
      notifyListeners();
      debugPrint(
        '[ExternalSpacingNotifier] notifyListeners() called, delta=$_heightDelta',
      );
    }
  }

  /// 重置高度为 0
  void reset() {
    updateHeight(0);
  }
}
