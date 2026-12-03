import 'dart:math';

import 'game_settings.dart';
import 'models.dart';

/// 扫雷游戏核心逻辑（纯 Dart，无 Flutter 依赖，可单测）
class MinesweeperGame {
  final int rows;
  final int cols;
  final int mineCount;
  final GameSettings settings;
  final Random _random;

  late List<List<Cell>> grid;
  GameStatus status = GameStatus.playing;
  int revealedCount = 0;
  int flagCount = 0;
  bool _minesPlaced = false;

  MinesweeperGame({
    required this.rows,
    required this.cols,
    required this.mineCount,
    this.settings = const GameSettings(),
    int? seed,
  })  : assert(mineCount < rows * cols),
        _random = Random(seed) {
    _initGrid();
  }

  MinesweeperGame.fromSpec(BoardSpec spec,
      {GameSettings settings = const GameSettings(), int? seed})
      : this(
            rows: spec.rows,
            cols: spec.cols,
            mineCount: spec.mines,
            settings: settings,
            seed: seed);

  void _initGrid() {
    grid = List.generate(
      rows,
      (r) => List.generate(cols, (c) => Cell(row: r, col: c)),
    );
    status = GameStatus.playing;
    revealedCount = 0;
    flagCount = 0;
    _minesPlaced = false;
    // 未开启首点安全时，初始化即布雷；开启时延迟到首次点击
    if (!settings.firstClickSafe) _placeMines();
  }

  void reset() => _initGrid();

  bool inBounds(int row, int col) =>
      row >= 0 && row < rows && col >= 0 && col < cols;

  /// 布雷：随机布置；safeRow/safeCol 非空时排除该位置（首点保护）
  void _placeMines({int? safeRow, int? safeCol}) {
    var candidates = List<int>.generate(rows * cols, (i) => i);
    if (safeRow != null && safeCol != null) {
      candidates.remove(safeRow * cols + safeCol);
    }
    candidates.shuffle(_random);
    for (var i = 0; i < mineCount && i < candidates.length; i++) {
      final idx = candidates[i];
      grid[idx ~/ cols][idx % cols].isMine = true;
    }
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        grid[r][c].adjacentMines =
            neighbors(r, c).where((n) => n.isMine).length;
      }
    }
    _minesPlaced = true;
  }

  Iterable<Cell> neighbors(int row, int col) sync* {
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        if (inBounds(row + dr, col + dc)) yield grid[row + dr][col + dc];
      }
    }
  }

  /// 左键：翻开格子。返回 true 表示状态有变化。
  bool reveal(int row, int col) {
    if (status != GameStatus.playing) return false;
    final cell = grid[row][col];
    // 已翻开或已插旗不可翻开；疑问格可以翻开（视为待确认的猜测）
    if (cell.isRevealed || cell.isFlagged) return false;

    // 首点安全：首次点击时布雷并排除首点，然后再翻开
    if (settings.firstClickSafe && !_minesPlaced) {
      _placeMines(safeRow: row, safeCol: col);
    }

    if (cell.isMine) {
      cell.state = CellState.exploded;
      _revealAllMines();
      status = GameStatus.lost;
      return true;
    }

    // 疑问格的标记在翻开时清除
    if (cell.isQuestion) cell.state = CellState.hidden;
    _floodReveal(cell);
    _checkWin();
    return true;
  }

  void _floodReveal(Cell cell) {
    final queue = <Cell>[cell];
    while (queue.isNotEmpty) {
      final c = queue.removeLast();
      // 已翻开 / 已插旗 / 疑问 一律不参与自动扩散
      if (c.isRevealed || c.isFlagged || c.isQuestion) continue;
      c.state = CellState.revealed;
      revealedCount++;
      if (c.adjacentMines == 0) {
        for (final n in neighbors(c.row, c.col)) {
          if (n.isHidden && !n.isMine) queue.add(n);
        }
      }
    }
  }

  /// 长按 / 右键 / 单击插旗：在「隐藏 → 插旗 → 疑问 → 隐藏」间循环
  /// 已翻开格无效；疑问格单击无作用由 UI 层控制，这里不区分入口
  bool cycleMark(int row, int col) {
    if (status != GameStatus.playing) return false;
    final cell = grid[row][col];
    if (cell.isRevealed) return false;
    switch (cell.state) {
      case CellState.hidden:
        cell.state = CellState.flagged;
        flagCount++;
      case CellState.flagged:
        cell.state = CellState.question;
        flagCount--;
      case CellState.question:
        cell.state = CellState.hidden;
      case CellState.revealed:
      case CellState.exploded:
        return false;
    }
    return true;
  }

  /// 单击插旗：隐藏 → 插旗 → 隐藏（不进入疑问态）
  bool toggleFlag(int row, int col) {
    if (status != GameStatus.playing) return false;
    final cell = grid[row][col];
    if (cell.isRevealed) return false;
    if (cell.isFlagged) {
      cell.state = CellState.hidden;
      flagCount--;
    } else {
      // 疑问格单击插旗则直接转为插旗
      cell.state = CellState.flagged;
      flagCount++;
    }
    return true;
  }

  /// 双键/和弦：已翻开数字格，若周围旗数等于数字则翻开周围未标记格
  bool chordReveal(int row, int col) {
    if (status != GameStatus.playing) return false;
    final cell = grid[row][col];
    if (!cell.isRevealed || cell.adjacentMines == 0) return false;

    final ns = neighbors(row, col).toList();
    final flags = ns.where((n) => n.isFlagged).length;
    if (flags != cell.adjacentMines) return false;

    final targets = ns
        .where((n) => n.isHidden || n.isQuestion)
        .toList();
    for (final t in targets) {
      if (t.isMine) {
        t.state = CellState.exploded;
        _revealAllMines();
        status = GameStatus.lost;
        return true;
      }
    }
    for (final t in targets) {
      if (t.isQuestion) t.state = CellState.hidden; // 清除疑问标记后再翻开
      _floodReveal(t);
    }
    _checkWin();
    return true;
  }

  /// 失败时揭示所有雷：包括已插旗的雷（记录 wasFlagged 供 UI 叠加显示）
  void _revealAllMines() {
    for (final row in grid) {
      for (final cell in row) {
        if (!cell.isMine) continue;
        if (cell.state == CellState.exploded) continue;
        cell.wasFlagged = cell.isFlagged;
        cell.state = CellState.revealed;
      }
    }
  }

  void _checkWin() {
    if (revealedCount == rows * cols - mineCount) {
      status = GameStatus.won;
    }
  }

  int get remainingMines => mineCount - flagCount;
}
