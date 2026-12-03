import 'package:flutter_test/flutter_test.dart';
import 'package:saolei/logic/game_settings.dart';
import 'package:saolei/logic/minesweeper_game.dart';
import 'package:saolei/logic/models.dart';

void main() {
  group('MinesweeperGame', () {
    test('首点安全默认开启', () {
      expect(const GameSettings().firstClickSafe, true);
      final game = MinesweeperGame(rows: 9, cols: 9, mineCount: 10, seed: 1);
      var mines = 0;
      for (final row in game.grid) {
        for (final cell in row) {
          if (cell.isMine) mines++;
        }
      }
      expect(mines, 0, reason: '首点安全开启时初始化不布雷');
    });

    test('首点安全关闭时初始化即布雷', () {
      final game = MinesweeperGame(
        rows: 9,
        cols: 9,
        mineCount: 10,
        settings: const GameSettings(firstClickSafe: false),
        seed: 1,
      );
      var mines = 0;
      for (final row in game.grid) {
        for (final cell in row) {
          if (cell.isMine) mines++;
        }
      }
      expect(mines, 10);
    });

    test('首点安全开启时第一次点击必不踩雷', () {
      // 遍历所有格子：无论首点在哪都不能输
      for (var i = 0; i < 100; i++) {
        final game = MinesweeperGame(
          rows: 5,
          cols: 5,
          mineCount: 12,
          settings: const GameSettings(firstClickSafe: true),
          seed: i,
        );
        final r = i ~/ 5 % 5, c = i % 5;
        game.reveal(r, c);
        expect(game.status, GameStatus.playing, reason: 'seed=$i 点击($r,$c)');
        expect(game.grid[r][c].isMine, false, reason: 'seed=$i 点击($r,$c)');
        // 不能误判胜利（修复前首点安全+首点非雷会全盘翻开）
        var mines = 0;
        for (final row in game.grid) {
          for (final cell in row) {
            if (cell.isMine) mines++;
          }
        }
        expect(mines, 12, reason: 'seed=$i 首点后必须已布雷');
      }
    });

    test('首点安全关闭时点击雷格即输', () {
      final game = MinesweeperGame(
        rows: 3,
        cols: 3,
        mineCount: 1,
        settings: const GameSettings(firstClickSafe: false),
        seed: 1,
      );
      var mineCell = game.grid[0][0];
      outer:
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          if (game.grid[r][c].isMine) {
            mineCell = game.grid[r][c];
            break outer;
          }
        }
      }
      game.reveal(mineCell.row, mineCell.col);
      expect(game.status, GameStatus.lost);
    });

    test('失败时全部雷被揭示，插旗的雷记录 wasFlagged', () {
      final game = MinesweeperGame(
        rows: 3,
        cols: 3,
        mineCount: 2,
        settings: const GameSettings(firstClickSafe: false),
        seed: 1,
      );
      // 给第一颗雷插旗
      Cell? flaggedMine;
      outer:
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          if (game.grid[r][c].isMine) {
            game.toggleFlag(r, c);
            flaggedMine = game.grid[r][c];
            break outer;
          }
        }
      }
      // 踩另一颗雷
      outer2:
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          if (game.grid[r][c].isMine && !game.grid[r][c].isFlagged) {
            game.reveal(r, c);
            break outer2;
          }
        }
      }
      expect(game.status, GameStatus.lost);
      // 所有雷都可见（revealed 或 exploded）
      for (final row in game.grid) {
        for (final cell in row) {
          if (cell.isMine) expect(cell.isHidden, false);
        }
      }
      // 插过旗的那颗雷记录了 wasFlagged
      expect(flaggedMine!.wasFlagged, true);
      expect(flaggedMine.isRevealed, true);
    });

    test('踩中雷则失败', () {
      final game = MinesweeperGame(
        rows: 3,
        cols: 3,
        mineCount: 1,
        settings: const GameSettings(firstClickSafe: false),
        seed: 1,
      );
      var mineCell = game.grid[0][0];
      outer:
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          if (game.grid[r][c].isMine) {
            mineCell = game.grid[r][c];
            break outer;
          }
        }
      }
      game.reveal(mineCell.row, mineCell.col);
      expect(game.status, GameStatus.lost);
    });

    test('翻开空白格会 flood 扩散', () {
      final game = MinesweeperGame(rows: 9, cols: 9, mineCount: 1, seed: 1);
      // 找一个非雷格翻开
      for (var r = 0; r < 9; r++) {
        for (var c = 0; c < 9; c++) {
          if (!game.grid[r][c].isMine) {
            game.reveal(r, c);
            break;
          }
        }
        if (game.revealedCount > 0) break;
      }
      expect(game.revealedCount, greaterThan(0));
    });

    test('插旗与取消', () {
      final game = MinesweeperGame(rows: 9, cols: 9, mineCount: 10, seed: 1);
      game.toggleFlag(0, 0);
      expect(game.grid[0][0].isFlagged, true);
      expect(game.flagCount, 1);
      expect(game.remainingMines, 9);
      game.toggleFlag(0, 0);
      expect(game.grid[0][0].isFlagged, false);
    });

    test('全部翻开非雷格后胜利', () {
      final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          if (game.grid[r][c].isMine) {
            game.toggleFlag(r, c);
          } else if (!game.grid[r][c].isRevealed) {
            game.reveal(r, c);
          }
        }
      }
      expect(game.status, GameStatus.won);
    });

    test('reset 恢复初始状态', () {
      final game = MinesweeperGame(rows: 9, cols: 9, mineCount: 10, seed: 1);
      game.reveal(0, 0);
      game.reset();
      expect(game.status, GameStatus.playing);
      expect(game.revealedCount, 0);
      expect(game.grid[0][0].isHidden, true);
    });
  });
}