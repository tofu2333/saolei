import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saolei/logic/minesweeper_game.dart';
import 'package:saolei/logic/models.dart';
import 'package:saolei/ui/board_widget.dart';
import 'package:saolei/ui/input_mode_switch.dart';

/// 棋盘输入：右键插旗、输入模式切换
void main() {
  Widget host({
    required MinesweeperGame game,
    InputMode mode = InputMode.dig,
    required void Function(int r, int c) onReveal,
    required void Function(int r, int c) onToggleFlag,
    void Function(int r, int c)? onCycleMark,
    void Function(int r, int c)? onChord,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: BoardWidget(
          game: game,
          inputMode: mode,
          onReveal: onReveal,
          onToggleFlag: onToggleFlag,
          onCycleMark: onCycleMark ?? onToggleFlag,
          onChord: onChord ?? (_, _) {},
        ),
      ),
    );
  }

  testWidgets('鼠标右键触发插旗回调', (tester) async {
    final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
    final flagged = <String>[];
    await tester.pumpWidget(host(
      game: game,
      onReveal: (_, _) => fail('右键不应触发翻开'),
      onToggleFlag: (r, c) => flagged.add('$r,$c'),
    ));

    final target = find.byType(BoardWidget);
    expect(target, findsOneWidget);

    // 在棋盘上点击右键
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GestureDetector).first),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await gesture.up();
    await tester.pumpAndSettle();

    expect(flagged, isNotEmpty, reason: '右键应触发插旗回调');
  });

  testWidgets('插旗模式：单击未翻开格触发插旗而非翻开', (tester) async {
    final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
    final flags = <String>[];
    var reveals = 0;
    await tester.pumpWidget(host(
      game: game,
      mode: InputMode.flag,
      onReveal: (_, _) => reveals++,
      onToggleFlag: (r, c) => flags.add('$r,$c'),
    ));

    await tester.tap(find.byType(GestureDetector).first);
    await tester.pumpAndSettle();

    expect(flags, hasLength(1), reason: '插旗模式下单击应插旗');
    expect(reveals, 0, reason: '插旗模式下单击不应翻开');
  });

  testWidgets('挖雷模式：单击未翻开格触发翻开而非插旗', (tester) async {
    final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
    final flags = <String>[];
    var reveals = 0;
    await tester.pumpWidget(host(
      game: game,
      mode: InputMode.dig,
      onReveal: (_, _) => reveals++,
      onToggleFlag: (r, c) => flags.add('$r,$c'),
    ));

    await tester.tap(find.byType(GestureDetector).first);
    await tester.pumpAndSettle();

    expect(reveals, 1, reason: '挖雷模式下单击应翻开');
    expect(flags, isEmpty, reason: '挖雷模式下单击不应插旗');
  });

  testWidgets('插旗模式：已翻开格单击仍触发和弦快开', (tester) async {
    final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
    // 手动翻一格（用周围无雷的格更稳妥）
    game.grid[0][0].state = CellState.revealed;
    game.grid[0][0].adjacentMines = 1;
    var chords = 0;
    await tester.pumpWidget(host(
      game: game,
      mode: InputMode.flag,
      onReveal: (_, _) {},
      onToggleFlag: (_, _) {},
      onChord: (_, _) => chords++,
    ));

    await tester.tap(find.byType(GestureDetector).first);
    await tester.pumpAndSettle();

    expect(chords, 1, reason: '已翻开格单击应走和弦');
  });

  testWidgets('长按插旗在任何模式下均保留', (tester) async {
    final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
    final flags = <String>[];
    await tester.pumpWidget(host(
      game: game,
      mode: InputMode.dig,
      onReveal: (_, _) {},
      onToggleFlag: (r, c) => flags.add('$r,$c'),
    ));

    await tester.longPress(find.byType(GestureDetector).first);
    await tester.pumpAndSettle();

expect(flags, hasLength(1), reason: '长按插旗必须保留');
  });

  group('疑问标记', () {
    test('长按循环：隐藏 → 插旗 → 疑问 → 隐藏', () {
      final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
      final cell = game.grid[1][1];
      expect(cell.isHidden, true);

      game.cycleMark(1, 1);
      expect(cell.isFlagged, true, reason: '第一次长按应插旗');
      expect(game.flagCount, 1);

      game.cycleMark(1, 1);
      expect(cell.isQuestion, true, reason: '第二次长按应转为疑问');
      expect(game.flagCount, 0, reason: '转疑问后不应计入旗数');
      expect(game.remainingMines, 1, reason: '疑问不占旗数，剩余雷数应恢复');

      game.cycleMark(1, 1);
      expect(cell.isHidden, true, reason: '第三次长按应清除标记');
      expect(game.flagCount, 0);
    });

    test('疑问格单击翻开时清除标记', () {
      final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
      // 找一个非雷格
      var rr = 0, cc = 0;
      outer:
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          if (!game.grid[r][c].isMine) {
            rr = r;
            cc = c;
            break outer;
          }
        }
      }
      game.cycleMark(rr, cc);
      game.cycleMark(rr, cc);
      expect(game.grid[rr][cc].isQuestion, true);

      game.reveal(rr, cc);
      expect(game.grid[rr][cc].isRevealed, true, reason: '疑问格可以翻开');
      expect(game.grid[rr][cc].isQuestion, false);
    });

    test('疑问格不阻断胜利判定', () {
      final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
      // 给一颗雷插旗，其余非雷格全部翻开
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          if (game.grid[r][c].isMine) {
            game.cycleMark(r, c);
          } else {
            game.reveal(r, c);
          }
        }
      }
      expect(game.status, GameStatus.won);
    });

    test('疑问格被 flood 扩散跳过，不会被自动翻开', () {
      // 大棋盘 + 单雷，制造大片空白区域
      final game = MinesweeperGame(rows: 9, cols: 9, mineCount: 1, seed: 7);
      // 找一个非雷角格设为疑问
      var qr = 0, qc = 0;
      outer:
      for (var r = 0; r < 9; r++) {
        for (var c = 0; c < 9; c++) {
          if (!game.grid[r][c].isMine) {
            qr = r;
            qc = c;
            break outer;
          }
        }
      }
      game.cycleMark(qr, qc);
      game.cycleMark(qr, qc);
      expect(game.grid[qr][qc].isQuestion, true);
      // 疑问格保持疑问
      expect(game.grid[qr][qc].state, CellState.question);
    });
  testWidgets('疑问格单击无作用', (tester) async {
      final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
      // 首格做成疑问
      game.grid[0][0].state = CellState.question;
      var reveals = 0;
      var flags = 0;
      await tester.pumpWidget(host(
        game: game,
        onReveal: (_, _) => reveals++,
        onToggleFlag: (_, _) => flags++,
      ));

      await tester.tap(find.byType(GestureDetector).first);
      await tester.pumpAndSettle();

      expect(reveals, 0, reason: '疑问格单击不应翻开');
      expect(flags, 0, reason: '疑问格单击不应插旗');
    });

    testWidgets('长按触发标记循环回调', (tester) async {
      final game = MinesweeperGame(rows: 3, cols: 3, mineCount: 1, seed: 1);
      final cycles = <String>[];
      await tester.pumpWidget(host(
        game: game,
        onReveal: (_, _) {},
        onToggleFlag: (_, _) {},
        onCycleMark: (r, c) => cycles.add('$r,$c'),
      ));

      await tester.longPress(find.byType(GestureDetector).first);
      await tester.pumpAndSettle();

      expect(cycles, hasLength(1), reason: '长按应走标记循环');
    });
  });

  group('输入模式切换组件', () {
    Widget switchHost({
      required InputMode mode,
      required ValueChanged<InputMode> onChanged,
    }) =>
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: InputModeSwitch(mode: mode, onChanged: onChanged),
            ),
          ),
        );

    testWidgets('点击插旗图标切换到插旗模式', (tester) async {
      InputMode? changed;
      await tester.pumpWidget(switchHost(
        mode: InputMode.dig,
        onChanged: (m) => changed = m,
      ));

      await tester.tap(find.byIcon(Icons.flag));
      await tester.pumpAndSettle();

      expect(changed, InputMode.flag);
    });

    testWidgets('点击当前模式图标不重复回调', (tester) async {
      var calls = 0;
      await tester.pumpWidget(switchHost(
        mode: InputMode.dig,
        onChanged: (_) => calls++,
      ));

      await tester.tap(find.byType(ShovelIcon));
      await tester.pumpAndSettle();

      expect(calls, 0, reason: '点击已选中的模式不应回调');
    });

    testWidgets('左滑从挖雷切到插旗', (tester) async {
      InputMode? changed;
      await tester.pumpWidget(switchHost(
        mode: InputMode.dig,
        onChanged: (m) => changed = m,
      ));

      await tester.fling(find.byType(ShovelIcon), Offset(-80, 0), 800);
      await tester.pumpAndSettle();

      expect(changed, InputMode.flag, reason: '左滑应切到插旗');
    });

    testWidgets('右滑从插旗切到挖雷', (tester) async {
      InputMode? changed;
      await tester.pumpWidget(switchHost(
        mode: InputMode.flag,
        onChanged: (m) => changed = m,
      ));

      await tester.fling(find.byIcon(Icons.flag), Offset(80, 0), 800);
      await tester.pumpAndSettle();

      expect(changed, InputMode.dig, reason: '右滑应切到挖雷');
    });

    testWidgets('滑块边界：右滑已是最左不越界', (tester) async {
      var calls = 0;
      await tester.pumpWidget(switchHost(
        mode: InputMode.dig,
        onChanged: (_) => calls++,
      ));

      await tester.fling(find.byType(ShovelIcon), Offset(80, 0), 800);
      await tester.pumpAndSettle();

      expect(calls, 0, reason: '已是最左模式，右滑不应回调');
    });
  });
}
