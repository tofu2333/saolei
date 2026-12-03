import 'package:flutter/material.dart';

import '../logic/game_settings.dart';

/// 游戏设置弹窗：开关项 + 说明，返回更新后的设置
Future<GameSettings?> showSettingsDialog(
    BuildContext context, GameSettings current) {
  return showDialog<GameSettings>(
    context: context,
    builder: (context) => _SettingsDialog(initial: current),
  );
}

class _SettingsDialog extends StatefulWidget {
  final GameSettings initial;

  const _SettingsDialog({required this.initial});

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  late GameSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('游戏设置'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SwitchTile(
            title: '首次点击安全',
            subtitle: '第一次点击的位置必定不是雷',
            value: _settings.firstClickSafe,
            onChanged: (v) =>
                setState(() => _settings = _settings.copyWith(firstClickSafe: v)),
          ),
          ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _settings),
          child: const Text('应用并重开'),
        ),
      ],
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }
}