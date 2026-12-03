import 'package:flutter/material.dart';

/// 游戏规则说明页
class RulesPage extends StatelessWidget {
  const RulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('游戏规则')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(
            icon: Icons.flag,
            title: '目标',
            items: const [
              '找出棋盘上所有非雷格子并翻开它们，即获胜。',
              '踩到任意一颗雷则游戏失败。',
            ],
          ),
          _Section(
            icon: Icons.touch_app,
            title: '基本操作',
            items: const [
              '点击：翻开一个未翻开的格子。',
              '长按 / 桌面右键：在「无标记 → 插旗 → 疑问 ? → 无标记」之间循环切换。',
              '疑问标记用于标记没把握的格子；疑问格单击无效，只能用长按/右键继续切换。',
              '点击已翻开的数字格：若周围旗数等于该数字，自动翻开周围其余格子（快开）。',
              '电脑 / 网页端：鼠标右键可直接切换标记。',
              '手机上可点击棋盘下方的图标滑块（铲子 = 挖雷，旗帜 = 插旗），也可以在该滑块上左右滑动切换单击行为。',
            ],
          ),
          _Section(
            icon: Icons.numbers,
            title: '数字含义',
            items: const [
              '翻开后显示的数字，表示它周围 8 格中雷的数量。',
              '空白格表示周围没有雷，翻开时会自动向外扩散翻开相邻区域。',
            ],
          ),
          _Section(
            icon: Icons.grid_on,
            title: '难度',
            items: const [
              '初级：9×9 棋盘，10 颗雷。',
              '中级：16×16 棋盘，40 颗雷。',
              '高级：16×30 棋盘，99 颗雷。',
            ],
          ),
          _Section(
            icon: Icons.emoji_events,
            title: '胜负判定',
            items: const [
              '胜利：翻开了所有非雷格子。',
              '失败：踩中雷，所有雷的位置会显示出来。',
              '顶部状态栏显示剩余雷数（总雷数 − 旗数），可随时点击刷新按钮重开一局。',
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> items;

  const _Section(
      {required this.icon, required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(child: Text(item)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}