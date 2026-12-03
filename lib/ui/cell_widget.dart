import 'package:flutter/material.dart';

import '../logic/models.dart';

/// 单个格子的绘制，尺寸由棋盘自适应传入
class CellWidget extends StatelessWidget {
  final Cell cell;
  final double size;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// 鼠标右键（桌面/Web）：快捷插旗/取消
  final VoidCallback? onSecondaryTap;

  const CellWidget({
    super.key,
    required this.cell,
    required this.size,
    required this.onTap,
    required this.onLongPress,
    this.onSecondaryTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = dark ? _DarkPalette.instance : _LightPalette.instance;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      onSecondaryTap: onSecondaryTap,
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: colors.background(cell),
          borderRadius: BorderRadius.circular(4),
          border: cell.isHidden || cell.isFlagged || cell.isQuestion
              ? Border(bottom: BorderSide(color: colors.hiddenBorder, width: 2))
              : Border.all(color: colors.revealedBorder),
        ),
        alignment: Alignment.center,
        child: _content(colors, iconSize: size * 0.6),
      ),
    );
  }

  Widget? _content(MsPalette colors, {required double iconSize}) {
    switch (cell.state) {
      case CellState.flagged:
        return Icon(Icons.flag, size: iconSize, color: colors.flag);
      case CellState.question:
        return Text(
          '?',
          style: TextStyle(
            fontSize: size * 0.62,
            fontWeight: FontWeight.bold,
            color: colors.question,
          ),
        );
      case CellState.exploded:
        return Icon(Icons.bolt, size: iconSize, color: colors.explodeIcon);
      case CellState.revealed:
        if (cell.isMine) {
          // 插旗标中的雷：✕ + 独立底色，表示这旗插对了
          if (cell.wasFlagged) {
            return Icon(Icons.close, size: iconSize, color: colors.flagHitIcon);
          }
          return Icon(Icons.brightness_7,
              size: iconSize, color: colors.mineIcon);
        }
        if (cell.adjacentMines > 0) {
          return Text(
            '${cell.adjacentMines}',
            style: TextStyle(
              fontSize: size * 0.52,
              fontWeight: FontWeight.bold,
              color: colors.number(cell.adjacentMines),
            ),
          );
        }
        return null;
      case CellState.hidden:
        return null;
    }
  }
}

/// 扫雷配色方案：明暗两套，不依赖 Material 默认色
abstract class MsPalette {
  const MsPalette();

  Color get hiddenBg;
  Color get hiddenBorder;
  Color get revealedBg;
  Color get revealedBorder;
  Color get mineBg;
  Color get flaggedMineBg;
  Color get explodedBg;
  Color get flag;
  Color get question;
  Color get flagHitIcon;
  Color get mineIcon;
  Color get explodeIcon;

  Color number(int n);

  Color background(Cell cell) => switch (cell.state) {
        CellState.hidden => hiddenBg,
        CellState.flagged => hiddenBg,
        CellState.question => hiddenBg,
        CellState.revealed when cell.isMine && cell.wasFlagged =>
          flaggedMineBg, // 插旗标中的雷：专属底色
        CellState.revealed => cell.isMine ? mineBg : revealedBg,
        CellState.exploded => explodedBg,
      };
}

class _LightPalette extends MsPalette {
  const _LightPalette._() : super();
  static const instance = _LightPalette._();

  @override
  Color get hiddenBg => const Color(0xFFA8C0E8); // 未翻开：钢蓝，与页面底色明显区分
  @override
  Color get hiddenBorder => const Color(0xFF7B97C6);
  @override
  Color get revealedBg => const Color(0xFFF6F8FC); // 翻开：近白但带描边，不与底色融合
  @override
  Color get revealedBorder => const Color(0xFFB8C4D6);
  @override
  Color get mineBg => const Color(0xFFFADBD8);
  @override
  Color get flaggedMineBg => const Color(0xFFC8E6C9); // 插旗标中：浅绿
  @override
  Color get explodedBg => const Color(0xFFE53935);
  @override
  Color get flag => const Color(0xFFD32F2F);
  @override
  Color get question => const Color(0xFF1565C0); // 疑问标记：蓝，区别于红旗
  @override
  Color get flagHitIcon => const Color(0xFF1B5E20); // ✕ 深绿
  @override
  Color get mineIcon => const Color(0xFF37474F);
  @override
  Color get explodeIcon => Colors.white;

  @override
  Color number(int n) => switch (n) {
        1 => const Color(0xFF1565C0),
        2 => const Color(0xFF2E7D32),
        3 => const Color(0xFFC62828),
        4 => const Color(0xFF4527A0),
        5 => const Color(0xFF8D4E41),
        6 => const Color(0xFF00838F),
        7 => const Color(0xFF263238),
        _ => const Color(0xFF78909C),
      };
}

class _DarkPalette extends MsPalette {
  const _DarkPalette._() : super();
  static const instance = _DarkPalette._();

  @override
  Color get hiddenBg => const Color(0xFF33415C); // 未翻开：深蓝灰，浮于页面底色
  @override
  Color get hiddenBorder => const Color(0xFF1F2A40);
  @override
  Color get revealedBg => const Color(0xFF232B3A); // 翻开：深灰，非纯黑，与底色区分
  @override
  Color get revealedBorder => const Color(0xFF3D4A63);
  @override
  Color get mineBg => const Color(0xFF4E3A3A);
  @override
  Color get flaggedMineBg => const Color(0xFF1E4620); // 插旗标中：深绿
  @override
  Color get explodedBg => const Color(0xFFD32F2F);
  @override
  Color get flag => const Color(0xFFFF7043);
  @override
  Color get question => const Color(0xFF64B5F6); // 疑问标记：亮蓝
  @override
  Color get flagHitIcon => const Color(0xFFA5D6A7); // ✕ 亮绿
  @override
  Color get mineIcon => const Color(0xFFFFB74D);
  @override
  Color get explodeIcon => Colors.white;

  @override
  Color number(int n) => switch (n) {
        1 => const Color(0xFF64B5F6),
        2 => const Color(0xFF81C784),
        3 => const Color(0xFFE57373),
        4 => const Color(0xFFBA68C8),
        5 => const Color(0xFFFFB74D),
        6 => const Color(0xFF4DD0E1),
        7 => const Color(0xFFECEFF1),
        _ => const Color(0xFF90A4AE),
      };
}
