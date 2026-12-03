import 'dart:convert';

/// 一条排雷成绩：用时（秒）+ 完成时间（本地时间）
class ScoreEntry implements Comparable<ScoreEntry> {
  final int seconds;
  final DateTime completedAt;

  const ScoreEntry({required this.seconds, required this.completedAt});

  Map<String, dynamic> toJson() => {
        's': seconds,
        't': completedAt.toIso8601String(),
      };

  static ScoreEntry fromJson(Map<String, dynamic> json) => ScoreEntry(
        seconds: json['s'] as int,
        completedAt: DateTime.parse(json['t'] as String),
      );

  @override
  int compareTo(ScoreEntry other) => seconds.compareTo(other.seconds);
}

/// 各榜单：升序保留最短 10 条，超出的新纪录若进不了前 10 则舍弃
/// 榜单键由 BoardSpec.storageKey 给出，自定义棋盘按尺寸独立成榜
class ScoreStore {
  static const int maxEntries = 10;

  /// 读取某榜单的原始 JSON 字符串（默认空串）
  final String Function(String key) readRaw;

  /// 写入某榜单的 JSON 字符串
  final void Function(String key, String value) writeRaw;

  const ScoreStore({required this.readRaw, required this.writeRaw});

  List<ScoreEntry> load(String key) {
    final raw = readRaw(key);
    if (raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => ScoreEntry.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort();
    } catch (_) {
      return const [];
    }
  }

  /// 提交成绩。返回榜上排名（1 起）；返回 null 表示未进前 10 被舍弃。
  int? submit(String key, ScoreEntry entry) {
    final entries = load(key).toList();
    if (entries.length >= maxEntries && entry.compareTo(entries.last) >= 0) {
      return null; // 比第 10 名还慢，舍弃
    }
    entries.add(entry);
    entries.sort();
    final rank = entries.indexOf(entry) + 1;
    if (entries.length > maxEntries) entries.removeLast();
    writeRaw(key, jsonEncode(entries.map((e) => e.toJson()).toList()));
    return rank;
  }
}