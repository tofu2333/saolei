import 'package:flutter/material.dart';

import '../logic/minesweeper_game.dart';
import '../logic/models.dart';
import 'cell_widget.dart';

/// 棋盘网格：根据可用空间自适应格子尺寸，最大化利用屏幕
/// 棋盘小于可用区域时放大（上限），大于时缩小并可滚动查看（下限）
class BoardWidget extends StatelessWidget {
  static const double minCell = 24; // 缩小下限：保证手指可点
  static const double maxCell = 56; // 放大上限：避免大屏格子过大
  static const double boardPadding = 24; // 棋盘四周预留
  static const double cellGap = 2; // 格子间隙（margin 1px × 2）

  final MinesweeperGame game;
  final InputMode inputMode;
  final void Function(int r, int c) onReveal;
  final void Function(int r, int c) onToggleFlag;
  final void Function(int r, int c) onCycleMark;
  final void Function(int r, int c) onChord;

  const BoardWidget({
    super.key,
    required this.game,
    this.inputMode = InputMode.dig,
    required this.onReveal,
    required this.onToggleFlag,
    required this.onCycleMark,
    required this.onChord,
  });

  /// 单击语义随输入模式切换
  /// - 已翻开格：和弦快开
  /// - 疑问格：单击无作用（只能用长按/右键切换标记）
  /// - 插旗模式：单击隐藏格插旗
  /// - 挖雷模式：单击翻开
  void _onCellTap(int r, int c) {
    final cell = game.grid[r][c];
    if (cell.isRevealed) {
      onChord(r, c);
      return;
    }
    if (cell.isQuestion) return; // 疑问格单击无效
    if (inputMode == InputMode.flag) {
      onToggleFlag(r, c);
    } else {
      onReveal(r, c);
    }
  }

  double _cellSize(BoxConstraints c) {
    final availW = c.maxWidth - boardPadding * 2;
    final availH = c.maxHeight - boardPadding * 2;
    final byW = (availW - cellGap * (game.cols - 1)) / game.cols;
    final byH = (availH - cellGap * (game.rows - 1)) / game.rows;
    final size = byW < byH ? byW : byH; // 取较小维度保证完整可见
    return size.clamp(minCell, maxCell);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = _cellSize(constraints);
        final needScroll = size == minCell; // 触底说明棋盘超出可视区，需要滚动
        final board = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < game.rows; r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var c = 0; c < game.cols; c++)
                    CellWidget(
                      cell: game.grid[r][c],
                      size: size,
                      onTap: () => _onCellTap(r, c),
                      onLongPress: () => onCycleMark(r, c),
                      // 桌面/Web 鼠标右键：与长按一致，在 旗/疑问/空 间切换
                      onSecondaryTap: () => onCycleMark(r, c),
                    ),
                ],
              ),
          ],
        );

        if (!needScroll) return Center(child: board);
        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: board,
          ),
        );
      },
    );
  }
}
