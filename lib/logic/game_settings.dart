/// 游戏设置（纯数据）
class GameSettings {
  /// 首次点击安全：第一次点击的位置必定不是雷（雷延迟到首点后布置并排除首点）
  final bool firstClickSafe;

  const GameSettings({
    this.firstClickSafe = true,
  });

  GameSettings copyWith({
    bool? firstClickSafe,
  }) =>
      GameSettings(
        firstClickSafe: firstClickSafe ?? this.firstClickSafe,
      );
}
