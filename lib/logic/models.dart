/// 单格状态
enum CellState { hidden, revealed, flagged, question, exploded }

/// 一格棋盘数据（纯数据，不含 UI 信息）
class Cell {
  final int row;
  final int col;
  bool isMine = false;
  int adjacentMines = 0;
  CellState state = CellState.hidden;

  /// 失败揭示时记录该雷格此前是否插过旗（用于 UI 叠加显示“插对了”）
  bool wasFlagged = false;

  Cell({required this.row, required this.col, this.isMine = false});

  bool get isHidden => state == CellState.hidden;
  bool get isRevealed => state == CellState.revealed;
  bool get isFlagged => state == CellState.flagged;
  bool get isQuestion => state == CellState.question;
}

/// 自定义棋盘参数
class CustomBoardConfig {
  final int rows;
  final int cols;
  final int mines;

  const CustomBoardConfig({
    this.rows = 20,
    this.cols = 20,
    this.mines = 60,
  });

  /// 行/列允许范围
  static const int minSide = 5;
  static const int maxSide = 40;

  /// 雷数上限：至少留出 9 格安全区
  int get maxMines => rows * cols - 9;

  CustomBoardConfig copyWith({int? rows, int? cols, int? mines}) =>
      CustomBoardConfig(
        rows: rows ?? this.rows,
        cols: cols ?? this.cols,
        mines: mines ?? this.mines,
      );

  String get label => '$rows×$cols';

  /// 榜单二级页签展示名，如 "20×20 · 60雷"
  String get boardLabel => '$rows×$cols · $mines雷';

  /// 持久化文本："rows,cols,mines"
  String get raw => '$rows,$cols,$mines';

  /// 解析 [raw]；格式非法返回 null
  static CustomBoardConfig? tryParse(String raw) {
    final parts = raw.split(',');
    if (parts.length != 3) return null;
    final r = int.tryParse(parts[0]);
    final c = int.tryParse(parts[1]);
    final m = int.tryParse(parts[2]);
    if (r == null || c == null || m == null) return null;
    return CustomBoardConfig(rows: r, cols: c, mines: m);
  }
}

/// 游戏难度
enum Difficulty { easy, medium, hard1, hard2, custom }

extension DifficultyLabel on Difficulty {
  /// 固定档位展示名（自定义档请用 BoardSpec.label）
  String get baseLabel => switch (this) {
        Difficulty.easy => '初级 9×9',
        Difficulty.medium => '中级 16×16',
        Difficulty.hard1 => '高级 16×30',
        Difficulty.hard2 => '高级 30×16',
        Difficulty.custom => '自定义',
      };
}

/// 一局棋盘规格：难度 + 实际尺寸/雷数 + 榜单键
class BoardSpec {
  final Difficulty difficulty;
  final CustomBoardConfig custom;

  const BoardSpec(this.difficulty, {this.custom = const CustomBoardConfig()});

  int get rows => switch (difficulty) {
        Difficulty.easy => 9,
        Difficulty.medium => 16,
        Difficulty.hard1 => 16,
        Difficulty.hard2 => 30,
        Difficulty.custom => custom.rows,
      };

  int get cols => switch (difficulty) {
        Difficulty.easy => 9,
        Difficulty.medium => 16,
        Difficulty.hard1 => 30,
        Difficulty.hard2 => 16,
        Difficulty.custom => custom.cols,
      };

  int get mines => switch (difficulty) {
        Difficulty.easy => 10,
        Difficulty.medium => 40,
        Difficulty.hard1 => 99,
        Difficulty.hard2 => 99,
        Difficulty.custom => custom.mines,
      };

  /// 榜单存储键：固定档位用难度名；自定义按「尺寸+雷数」独立成榜
  String get storageKey => difficulty == Difficulty.custom
      ? 'custom_${rows}x${cols}_$mines'
      : difficulty.name;

  /// 菜单/榜单展示名
  String get label => difficulty == Difficulty.custom
      ? '自定义 ${custom.boardLabel}'
      : difficulty.baseLabel;
}

/// 游戏进行状态
enum GameStatus { playing, won, lost }

/// 单击行为模式：移动端可切换「单击挖雷 / 单击插旗」
enum InputMode {
  dig,
  flag;

  String get label => switch (this) {
        InputMode.dig => '挖雷',
        InputMode.flag => '插旗',
      };
}
