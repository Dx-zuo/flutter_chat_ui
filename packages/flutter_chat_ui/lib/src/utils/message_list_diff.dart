import 'package:diffutil_dart/diffutil.dart' as diffutil;
import 'package:flutter_chat_core/flutter_chat_core.dart';

/// A [diffutil.ListDiffDelegate] implementation for comparing lists of [Message] objects.
///
/// Used by `diffutil_dart` to calculate differences between old and new message lists
/// for efficient updates in animated lists.
class MessageListDiff extends diffutil.ListDiffDelegate<Message> {
  /// Creates a diff delegate for comparing two message lists.
  MessageListDiff(super.oldList, super.newList);

  /// Checks if the content of two messages at the given positions is the same.
  ///
  /// 注意：原实现使用 `equalityChecker` 进行深度比较，但这会导致问题：
  /// - metadata 中包含 matrixEvent 等运行时对象，每次 sync 都是新对象
  /// - status 变化（如 sending -> sent）会导致比较失败
  /// - 这会触发 _onChanged，执行 remove + insert 动画，导致视觉闪烁
  ///
  /// 修改后：只比较 ID。由于 areItemsTheSame 已经比较了 ID，
  /// 如果 ID 相同就认为内容相同，避免不必要的动画。
  /// 内容变化会在下一帧自动更新渲染。
  @override
  bool areContentsTheSame(int oldItemPosition, int newItemPosition) =>
      oldList[oldItemPosition].id == newList[newItemPosition].id;

  /// Checks if two messages at the given positions represent the same item.
  /// Compares messages based on their unique [id].
  @override
  bool areItemsTheSame(int oldItemPosition, int newItemPosition) =>
      oldList[oldItemPosition].id == newList[newItemPosition].id;
}
