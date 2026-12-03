import 'package:flutter_test/flutter_test.dart';
import 'package:saolei/logic/models.dart';
import 'package:saolei/logic/score_store.dart';

void main() {
  group('ScoreStore', () {
    late Map<String, String> storage;
    late ScoreStore store;

    setUp(() {
      storage = {};
      store = ScoreStore(
        readRaw: (k) => storage[k] ?? '',
        writeRaw: (k, v) => storage[k] = v,
      );
    });

    ScoreEntry e(int s, {int hour = 0}) => ScoreEntry(
          seconds: s,
          completedAt: DateTime(2026, 1, 1, hour),
        );

    test('空榜提交返回第 1 名', () {
      final rank = store.submit(Difficulty.easy.name, e(60));
      expect(rank, 1);
      expect(store.load(Difficulty.easy.name).length, 1);
    });

    test('升序排序', () {
      store.submit(Difficulty.easy.name, e(90));
      store.submit(Difficulty.easy.name, e(30));
      store.submit(Difficulty.easy.name, e(60));
      final secs =
          store.load(Difficulty.easy.name).map((x) => x.seconds).toList();
      expect(secs, [30, 60, 90]);
    });

    test('最多保留 10 条，慢的被舍弃', () {
      for (var i = 1; i <= 10; i++) {
        store.submit(Difficulty.easy.name, e(i * 10));
      }
      // 比 100 慢，舍弃
      expect(store.submit(Difficulty.easy.name, e(999)), isNull);
      expect(store.load(Difficulty.easy.name).length, 10);
      expect(store.load(Difficulty.easy.name).last.seconds, 100);
    });

    test('超过 10 条时更快的挤掉最慢的', () {
      for (var i = 1; i <= 10; i++) {
        store.submit(Difficulty.easy.name, e(i * 10));
      }
      final rank = store.submit(Difficulty.easy.name, e(5));
      expect(rank, 1);
      final secs =
          store.load(Difficulty.easy.name).map((x) => x.seconds).toList();
      expect(secs.first, 5);
      expect(secs.length, 10);
      expect(secs.contains(100), false); // 最慢的 100 被挤掉
    });

    test('难度之间互不影响', () {
      store.submit(Difficulty.easy.name, e(10));
      store.submit(Difficulty.hard1.name, e(500));
      expect(store.load(Difficulty.easy.name).first.seconds, 10);
      expect(store.load(Difficulty.hard1.name).first.seconds, 500);
    });

    test('自定义榜单按尺寸与雷数独立成键', () {
      final a = BoardSpec(
          Difficulty.custom,
          custom: const CustomBoardConfig(rows: 12, cols: 20, mines: 30));
      final b = BoardSpec(
          Difficulty.custom,
          custom: const CustomBoardConfig(rows: 12, cols: 20, mines: 45));
      store.submit(a.storageKey, e(10));
      expect(store.load(a.storageKey).length, 1);
      expect(store.load(b.storageKey), isEmpty);
      expect(a.storageKey, isNot(b.storageKey));
    });

    test('高级档尺寸与榜单键', () {
      const expert = BoardSpec(Difficulty.hard2);
      expect(expert.rows, 30);
      expect(expert.cols, 16);
      expect(expert.mines, 99);
      expect(expert.storageKey, 'hard2');
      expect(expert.label, '高级 30×16');
    });

    test('JSON 序列化往返', () {
      store.submit(Difficulty.easy.name, e(42, hour: 13));
      final raw = storage[Difficulty.easy.name]!;
      final reloaded = ScoreStore(
        readRaw: (_) => raw,
        writeRaw: (_, _) {},
      ).load(Difficulty.easy.name);
      expect(reloaded.first.seconds, 42);
      expect(reloaded.first.completedAt.hour, 13);
    });
  });
}