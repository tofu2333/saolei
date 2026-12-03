import 'package:flutter/material.dart';

import '../logic/models.dart';
import '../logic/score_store.dart';

/// 排行榜页：按难度查看用时最短的前 10 条记录
///
/// 一级页签为固定四档 + 「自定义」；选中自定义时，若用户有自定义过的棋盘，
/// 下方再出现第二行页签，按「尺寸+雷数」分别查看各自榜单。
class LeaderboardPage extends StatelessWidget {
  final ScoreStore store;
  final BoardSpec spec;

  /// 用户自定义过的棋盘（按首次使用顺序）
  final List<CustomBoardConfig> customBoards;

  const LeaderboardPage({
    super.key,
    required this.store,
    required this.spec,
    this.customBoards = const [],
  });

  String _fmtTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _fmtDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  /// 一级页签：固定四档 + 通用「自定义」
  List<Difficulty> get _tabs => Difficulty.values;

  /// 自定义二级页签对应的棋盘列表；当前配置不在列表中时补到末尾
  List<CustomBoardConfig> get _customTabs {
    final list = [...customBoards];
    if (spec.difficulty == Difficulty.custom) {
      final exists = list.any((c) =>
          c.rows == spec.custom.rows &&
          c.cols == spec.custom.cols &&
          c.mines == spec.custom.mines);
      if (!exists) list.add(spec.custom);
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabs;
    final initialIndex = tabs.indexOf(spec.difficulty).clamp(0, tabs.length - 1);
    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialIndex,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('排雷排行'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              for (final d in tabs)
                Tab(
                  text: d == Difficulty.custom
                      ? d.baseLabel
                      : BoardSpec(d).label,
                ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final d in tabs)
              d == Difficulty.custom
                  ? _buildCustomPane(context)
                  : _buildList(context, BoardSpec(d)),
          ],
        ),
      ),
    );
  }

  /// 自定义页：有自定义棋盘则显示二级页签，否则提示
  Widget _buildCustomPane(BuildContext context) {
    final boards = _customTabs;
    if (boards.isEmpty) {
      return const Center(child: Text('还没有自定义棋盘的记录'));
    }
    final initialIndex =
        boards.indexWhere((c) => c.rows == spec.custom.rows &&
            c.cols == spec.custom.cols &&
            c.mines == spec.custom.mines);
    return DefaultTabController(
      length: boards.length,
      initialIndex: initialIndex < 0 ? 0 : initialIndex,
      child: Column(
        children: [
          TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final c in boards) Tab(text: c.boardLabel)],
          ),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              children: [
                for (final c in boards)
                  _buildList(
                    context,
                    BoardSpec(Difficulty.custom, custom: c),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context, BoardSpec t) {
    final entries = store.load(t.storageKey);
    if (entries.isEmpty) {
      return const Center(child: Text('暂无记录，快去赢一局吧'));
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final e = entries[i];
        final medal = switch (i) {
          0 => '🥇',
          1 => '🥈',
          2 => '🥉',
          _ => '${i + 1}',
        };
        return ListTile(
          leading: SizedBox(
            width: 36,
            child: Center(
              child: Text(
                medal,
                style: i < 3
                    ? const TextStyle(fontSize: 22)
                    : const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
              ),
            ),
          ),
          title: Text(
            _fmtTime(e.seconds),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          trailing: Text(
            _fmtDate(e.completedAt),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );
      },
    );
  }
}