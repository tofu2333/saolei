import 'dart:math';

import 'package:flutter/material.dart';

/// 排雷胜利庆祝画面：多种风格随机展示，均带用时统计
Future<void> showWinDialog(
  BuildContext context, {
  required int seconds,
  required bool madeTop10,
  required int rank,
  required VoidCallback onRestart,
}) {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => _WinDialog(
      seconds: seconds,
      madeTop10: madeTop10,
      rank: rank,
      onRestart: onRestart,
    ),
  );
}

class _WinDialog extends StatefulWidget {
  final int seconds;
  final bool madeTop10;
  final int rank;
  final VoidCallback onRestart;

  const _WinDialog({
    required this.seconds,
    required this.madeTop10,
    required this.rank,
    required this.onRestart,
  });

  @override
  State<_WinDialog> createState() => _WinDialogState();
}

class _WinDialogState extends State<_WinDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final _WinStyle _style;

  @override
  void initState() {
    super.initState();
    _style = _winStyles[Random().nextInt(_winStyles.length)];
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _timeLabel {
    final m = widget.seconds ~/ 60;
    final s = widget.seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: Tween(begin: 0.0, end: 1.0).animate(
                CurvedAnimation(
                    parent: _controller, curve: Curves.elasticOut),
              ),
              child: _style.buildIcon(),
            ),
            const SizedBox(height: 12),
            Text(
              _style.title,
              style:
                  const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(_style.subtitle, style: TextStyle(color: theme.hintColor)),
            const SizedBox(height: 20),
            _buildStats(theme),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                widget.onRestart();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('再来一局'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStats(ThemeData theme) {
    final timeCard = _StatCard(
      icon: Icons.timer,
      label: '用时',
      value: _timeLabel,
      color: theme.colorScheme.primary,
    );
    if (!widget.madeTop10) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          timeCard,
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        timeCard,
        const SizedBox(width: 12),
        _StatCard(
          icon: Icons.leaderboard,
          label: '排行榜',
          value: '第 ${widget.rank} 名',
          color: const Color(0xFFFFB300),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// 胜利画面风格集合，随机抽取一个展示
class _WinStyle {
  final String title;
  final String subtitle;
  final Widget Function() buildIcon;

  const _WinStyle(this.title, this.subtitle, this.buildIcon);
}

final _winStyles = [
  _WinStyle(
    '排雷成功！',
    '雷区已全部排除，干得漂亮',
    () => Icon(
      Icons.emoji_events,
      size: 96,
      color: Color(0xFFFFB300),
      shadows: [Shadow(color: Color(0x66FFB300), blurRadius: 24)],
    ),
  ),
  _WinStyle(
    '完美扫雷！',
    '一颗雷都没踩到，太稳了',
    () => Icon(
      Icons.military_tech,
      size: 96,
      color: Color(0xFF42A5F5),
      shadows: [Shadow(color: Color(0x6642A5F5), blurRadius: 24)],
    ),
  ),
  _WinStyle(
    '雷区清空！',
    '指挥官，任务完成',
    () => Icon(
      Icons.workspace_premium,
      size: 96,
      color: Color(0xFFAB47BC),
      shadows: [Shadow(color: Color(0x66AB47BC), blurRadius: 24)],
    ),
  ),
  _WinStyle(
    '胜利！',
    '运气与实力的完美结合',
    () => Icon(
      Icons.celebration,
      size: 96,
      color: Color(0xFFEF5350),
      shadows: [Shadow(color: Color(0x66EF5350), blurRadius: 24)],
    ),
  ),
];
