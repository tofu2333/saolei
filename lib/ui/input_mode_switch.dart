import 'package:flutter/material.dart';

import '../logic/models.dart';

/// 单击行为切换：纯图标滑块（铲子 = 挖雷 / 旗帜 = 插旗）
/// 支持点击某一段切换，也支持在组件上左右滑动切换
class InputModeSwitch extends StatelessWidget {
  static const _items = [InputMode.dig, InputMode.flag];
  static const double _thumbSize = 34;
  static const double _gap = 6;

  final InputMode mode;
  final ValueChanged<InputMode> onChanged;
  final double scale;

  const InputModeSwitch({
    super.key,
    required this.mode,
    required this.onChanged,
    this.scale = 1,
  });

  static Widget _iconOf(InputMode m, {required double size, required Color color}) =>
      switch (m) {
        InputMode.dig => ShovelIcon(size: size, color: color),
        InputMode.flag => Icon(Icons.flag, size: size, color: color),
      };

  void _select(int index) {
    final target = _items[index.clamp(0, _items.length - 1)];
    if (target != mode) onChanged(target);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final iconSize = 21 * scale;
    return Semantics(
      button: true,
      label: '单击行为：${mode.label}，左右滑动或点击切换',
      child: GestureDetector(
        // 左右滑动切换
        onHorizontalDragEnd: (details) {
          final v = details.primaryVelocity ?? 0;
          if (v < 0) {
            _select(_items.indexOf(mode) + 1);
          } else if (v > 0) {
            _select(_items.indexOf(mode) - 1);
          }
        },
        child: Container(
          padding: EdgeInsets.all(3 * scale),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < _items.length; i++) ...[
                if (i > 0) SizedBox(width: _gap * scale),
                _thumb(
                  scheme: scheme,
                  item: _items[i],
                  selected: _items[i] == mode,
                  iconSize: iconSize,
                  // 点击切换
                  onTap: () => _select(i),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb({
    required ColorScheme scheme,
    required InputMode item,
    required bool selected,
    required double iconSize,
    required VoidCallback onTap,
  }) {
    final isFlag = item == InputMode.flag;
    // 插旗态用红色系高亮，挖雷态用主色系
    final activeBg = selected
        ? (isFlag ? scheme.errorContainer : scheme.primaryContainer)
        : Colors.transparent;
    final activeIcon = selected
        ? (isFlag ? scheme.onErrorContainer : scheme.onPrimaryContainer)
        : scheme.onSurfaceVariant.withValues(alpha: 0.6);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: _thumbSize * scale,
        height: _thumbSize * scale,
        decoration: BoxDecoration(
          color: activeBg,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: _iconOf(item, size: iconSize, color: activeIcon),
      ),
    );
  }
}

/// 自绘铲子图标（Material Icons 未提供铲子形状）
/// 构成：顶部 T 形把手 + 细杆 + 底部圆头铲刃
class ShovelIcon extends StatelessWidget {
  final double size;
  final Color color;

  const ShovelIcon({super.key, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ShovelPainter(color: color)),
    );
  }
}

class _ShovelPainter extends CustomPainter {
  final Color color;

  const _ShovelPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // 顶部 T 形把手
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.28, h * 0.06, w * 0.44, h * 0.10),
        Radius.circular(w * 0.05),
      ),
      paint,
    );

    // 细杆
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.445, h * 0.14, w * 0.11, h * 0.44),
        Radius.circular(w * 0.03),
      ),
      paint,
    );

    // 铲刃：上宽下窄，底部圆角收尖
    final blade = Path()
      ..moveTo(w * 0.32, h * 0.56)
      ..lineTo(w * 0.68, h * 0.56)
      ..lineTo(w * 0.62, h * 0.88)
      ..quadraticBezierTo(w * 0.50, h * 0.99, w * 0.38, h * 0.88)
      ..close();
    canvas.drawPath(blade, paint);
  }

  @override
  bool shouldRepaint(covariant _ShovelPainter oldDelegate) =>
      oldDelegate.color != color;
}