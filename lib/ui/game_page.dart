import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/game_settings.dart';
import '../logic/minesweeper_game.dart';
import '../logic/models.dart';
import '../logic/score_store.dart';
import 'board_widget.dart';
import 'custom_board_dialog.dart';
import 'input_mode_switch.dart';
import 'leaderboard_page.dart';
import 'rules_page.dart';
import 'settings_dialog.dart';
import 'win_dialog.dart';

/// 游戏主页面：持有 MinesweeperGame，把事件转发给逻辑层并 setState 重建
class GamePage extends StatefulWidget {
  final ThemeMode themeMode;
  final VoidCallback onCycleTheme;

  const GamePage({
    super.key,
    required this.themeMode,
    required this.onCycleTheme,
  });

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  static const _keyPrefix = 'saolei.scores.';
  static const _keyCustomConfig = 'saolei.custom.config';

  /// 用户自定义过的棋盘列表（"行,列,雷" 字符串，按首次使用顺序）
  static const _keyCustomBoards = 'saolei.custom.boards';

  BoardSpec _spec = const BoardSpec(Difficulty.easy);
  CustomBoardConfig _custom = const CustomBoardConfig();
  List<CustomBoardConfig> _customBoards = const [];
  GameSettings _settings = const GameSettings();
  late MinesweeperGame _game;

  /// 单击行为：移动端可切换「单击挖雷 / 单击插旗」
  InputMode _inputMode = InputMode.dig;

  // 计时：首步开始，终局停止
  Stopwatch _watch = Stopwatch();
  Timer? _ticker;
  int _elapsedSeconds = 0;

  late ScoreStore _store;

  @override
  void initState() {
    super.initState();
    _game = MinesweeperGame.fromSpec(_spec, settings: _settings);
    _store = ScoreStore(
      readRaw: _readScores,
      writeRaw: _writeScores,
    );
    _loadScores();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  // ---------- 成绩持久化（SharedPreferences） ----------

  final Map<String, String> _scoreCache = {};

  String _readScores(String key) => _scoreCache[key] ?? '';

  void _writeScores(String key, String value) {
    _scoreCache[key] = value;
    SharedPreferences.getInstance()
        .then((p) => p.setString('$_keyPrefix$key', value));
  }

  /// 启动时从磁盘加载一次
  Future<void> _loadScores() async {
    final p = await SharedPreferences.getInstance();
    for (final d in Difficulty.values) {
      final key = BoardSpec(d).storageKey;
      _scoreCache[key] = p.getString('$_keyPrefix$key') ?? '';
    }
    // 自定义棋盘列表 + 已存的自定义榜单
    final rawBoards = p.getStringList(_keyCustomBoards) ?? const <String>[];
    final boards = <CustomBoardConfig>[];
    for (final raw in rawBoards) {
      final config = CustomBoardConfig.tryParse(raw);
      if (config == null) continue;
      boards.add(config);
      final key =
          BoardSpec(Difficulty.custom, custom: config).storageKey;
      _scoreCache[key] = p.getString('$_keyPrefix$key') ?? '';
    }
    _customBoards = boards;
    // 自定义配置
    final raw = p.getString(_keyCustomConfig);
    if (raw != null) {
      final config = CustomBoardConfig.tryParse(raw);
      if (config != null) {
        _custom = config;
        if (_spec.difficulty == Difficulty.custom) {
          _spec = BoardSpec(Difficulty.custom, custom: _custom);
        }
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveCustomConfig(CustomBoardConfig config) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_keyCustomConfig, config.raw);
  }

  /// 记录自定义棋盘到「用过的列表」（去重，保留首次顺序）
  Future<void> _rememberCustomBoard(CustomBoardConfig config) async {
    final exists = _customBoards.any((c) =>
        c.rows == config.rows &&
        c.cols == config.cols &&
        c.mines == config.mines);
    if (exists) return;
    _customBoards = [..._customBoards, config];
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
      _keyCustomBoards,
      _customBoards.map((c) => c.raw).toList(),
    );
  }

  // ---------- 计时 ----------

  void _startTimerIfNeeded() {
    if (_ticker != null) return; // 已在计时
    _watch = Stopwatch()..start();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds = _watch.elapsed.inSeconds);
    });
  }

  void _stopTimer() {
    _ticker?.cancel();
    _ticker = null;
    _watch.stop();
  }

  // ---------- 游戏事件 ----------

  void _onReveal(int r, int c) {
    _startTimerIfNeeded();
    setState(() {
      _game.reveal(r, c);
      _afterMove();
    });
  }

  void _onToggleFlag(int r, int c) {
    setState(() => _game.toggleFlag(r, c));
  }

  /// 长按 / 右键：隐藏 → 插旗 → 疑问 → 隐藏 循环
  void _onCycleMark(int r, int c) {
    setState(() => _game.cycleMark(r, c));
  }

  void _onChord(int r, int c) {
    _startTimerIfNeeded();
    setState(() {
      _game.chordReveal(r, c);
      _afterMove();
    });
  }

  void _afterMove() {
    if (_game.status != GameStatus.playing) {
      _stopTimer();
      WidgetsBinding.instance.addPostFrameCallback((_) => _showResult());
    }
  }

  void _showResult() {
    // 胜利：记录成绩并弹庆祝画面
    if (_game.status == GameStatus.won) {
      _recordWin();
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(days: 1),
        backgroundColor: const Color(0xFFC62828),
        content: const Text('踩雷了 💥 点击重开'),
        action: SnackBarAction(
          label: '重开',
          textColor: Colors.white,
          onPressed: _restart,
        ),
      ),
    );
  }

  void _recordWin() {
    final seconds = _watch.elapsed.inSeconds;
    final rank = _store.submit(
      _spec.storageKey,
      ScoreEntry(seconds: seconds, completedAt: DateTime.now()),
    );
    showWinDialog(
      context,
      seconds: seconds,
      madeTop10: rank != null,
      rank: rank ?? 0,
      onRestart: _restart,
    );
  }

  void _restart() {
    ScaffoldMessenger.of(context).clearSnackBars();
    _stopTimer();
    setState(() {
      _elapsedSeconds = 0;
      _game.reset();
    });
  }

  void _changeDifficulty(Difficulty d) {
    if (d == Difficulty.custom) {
      _openCustom();
      return;
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    _stopTimer();
    setState(() {
      _spec = BoardSpec(d);
      _elapsedSeconds = 0;
      _game = MinesweeperGame.fromSpec(_spec, settings: _settings);
    });
  }

  /// 自定义档：先弹窗取参数，再开局
  Future<void> _openCustom() async {
    final config = await showCustomBoardDialog(context, _custom);
    if (config == null || !mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    _stopTimer();
    await _saveCustomConfig(config);
    await _rememberCustomBoard(config);
    if (!mounted) return;
    setState(() {
      _custom = config;
      _spec = BoardSpec(Difficulty.custom, custom: config);
      _elapsedSeconds = 0;
      _game = MinesweeperGame.fromSpec(_spec, settings: _settings);
    });
  }

  Future<void> _openSettings() async {
    final result = await showSettingsDialog(context, _settings);
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    _stopTimer();
    setState(() {
      _settings = result;
      _elapsedSeconds = 0;
      // 设置影响布雷时机，应用后重开一局
      _game = MinesweeperGame.fromSpec(_spec, settings: result);
    });
  }

  /// 三态主题图标：跟随系统 / 白天 / 黑夜
  static IconData _themeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.system => Icons.brightness_auto,
        ThemeMode.light => Icons.light_mode,
        ThemeMode.dark => Icons.dark_mode,
      };

  static String _themeTooltip(ThemeMode mode) => switch (mode) {
        ThemeMode.system => '主题：跟随系统（点击切换为白天）',
        ThemeMode.light => '主题：白天（点击切换为黑夜）',
        ThemeMode.dark => '主题：黑夜（点击切换为跟随系统）',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('扫雷'),
        actions: [
          _DifficultyMenu(spec: _spec, onChanged: _changeDifficulty),
          IconButton(
            tooltip: '重新开始',
            icon: const Icon(Icons.refresh),
            onPressed: _restart,
          ),
          IconButton(
            tooltip: '排雷排行',
            icon: const Icon(Icons.leaderboard),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LeaderboardPage(
                  store: _store,
                  spec: _spec,
                  customBoards: _customBoards,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: _themeTooltip(widget.themeMode),
            icon: Icon(_themeIcon(widget.themeMode)),
            onPressed: widget.onCycleTheme,
          ),
          IconButton(
            tooltip: '游戏设置',
            icon: const Icon(Icons.settings),
            onPressed: _openSettings,
          ),
          IconButton(
            tooltip: '游戏规则',
            icon: const Icon(Icons.help_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RulesPage()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _StatusBar(
            game: _game,
            elapsedSeconds: _elapsedSeconds,
          ),
          Expanded(
            // BoardWidget 内部自行决定居中还是滚动
            child: BoardWidget(
              game: _game,
              inputMode: _inputMode,
              onReveal: _onReveal,
              onToggleFlag: _onToggleFlag,
              onCycleMark: _onCycleMark,
              onChord: _onChord,
            ),
          ),
          // 单击行为切换：独立放在棋盘下方，不再与计时同排
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  InputModeSwitch(
                    mode: _inputMode,
                    onChanged: (m) => setState(() => _inputMode = m),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DifficultyMenu extends StatelessWidget {
  final BoardSpec spec;
  final ValueChanged<Difficulty> onChanged;

  const _DifficultyMenu({required this.spec, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Difficulty>(
      onSelected: onChanged,
      itemBuilder: (_) => Difficulty.values
          .map((d) => PopupMenuItem(
                value: d,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        d == Difficulty.custom
                            ? (spec.difficulty == Difficulty.custom
                                ? spec.label
                                : '${d.baseLabel}…')
                            : BoardSpec(d).label,
                      ),
                    ),
                    // 固定宽度占位：勾选与否宽度一致，避免最宽行随选中项变化导致菜单宽度跳动
                    if (d == spec.difficulty)
                      const Icon(Icons.check, size: 18)
                    else
                      const SizedBox(width: 18),
                  ],
                ),
              ))
          .toList(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(spec.label),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}

/// 状态栏：随屏宽自适应字号/图标，避免小屏过大、大屏过小
class _StatusBar extends StatelessWidget {
  final MinesweeperGame game;
  final int elapsedSeconds;

  const _StatusBar({
    required this.game,
    required this.elapsedSeconds,
  });

  String get _timeLabel {
    final m = elapsedSeconds ~/ 60;
    final s = elapsedSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
   
    final dark = Theme.of(context).brightness == Brightness.dark;
    final flagColor = dark ? const Color(0xFFFF7043) : const Color(0xFFD32F2F);
    final icon = switch (game.status) {
      GameStatus.playing => Icons.sentiment_satisfied,
      GameStatus.won => Icons.emoji_events,
      GameStatus.lost => Icons.sentiment_very_dissatisfied,
    };
    return LayoutBuilder(builder: (context, constraints) {
      // 基于屏宽缩放：手机 ~360 起步，桌面可达 1000+
      final scale = (constraints.maxWidth / 420).clamp(0.8, 1.8);
      final fontSize = 18 * scale;
      final iconSize = 24 * scale;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.flag, color: flagColor, size: iconSize),
              const SizedBox(width: 4),
              Text('${game.remainingMines}',
                  style: TextStyle(
                      fontSize: fontSize, fontWeight: FontWeight.bold)),
              SizedBox(width: 32 * scale),
              Icon(icon, size: iconSize),
              SizedBox(width: 32 * scale),
              Icon(Icons.timer, size: iconSize),
              const SizedBox(width: 4),
              Text(_timeLabel,
                  style: TextStyle(
                      fontSize: fontSize, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
    });
  }
}

