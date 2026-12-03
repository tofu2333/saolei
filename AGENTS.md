# AGENTS.md

本文件面向在本仓库工作的 AI 编码代理。人类可读的项目介绍见 [README.md](README.md)。

## 项目定位

Flutter 扫雷游戏，全中文界面，运行时依赖只有 `shared_preferences`。改动优先保持「依赖极简、逻辑与 UI 分离」两条底线。

## 常用命令

```bash
flutter pub get          # 安装依赖
flutter analyze          # 静态分析（提交前必须通过，不得新增 warning）
flutter test             # 全量测试（提交前必须全绿）
flutter test test/score_store_test.dart   # 单文件测试
flutter run -d chrome    # 本地跑 Web
flutter run -d windows   # 本地跑桌面
```

## 代码组织与硬性约束

### 分层规则（必须遵守）

- `lib/logic/` **禁止 import Flutter**（不得出现 `package:flutter/*`）。这一层是纯 Dart，所有游戏规则变更必须在这里实现并保持可单测。
- `lib/ui/` 只做绘制与事件转发，不得在 Widget 里复制游戏规则（例如胜利判定、布雷、扩散逻辑）。发现规则散落在 UI 层，应上移到 `MinesweeperGame`。
- `lib/main.dart` 只负责应用入口、主题模式恢复与切换，不承载游戏状态。

### 核心数据结构

- `CellState` 五态：`hidden / revealed / flagged / question / exploded`。新增状态需同步检查 `CellWidget` 绘制、`MinesweeperGame` 各方法的守卫条件、`flagCount` 维护。
- `Cell.wasFlagged` 仅在失败揭示时写入，用于 UI 叠加「插对了」的底色，不参与逻辑判定。
- `BoardSpec` 是行列/雷数/榜单键的**唯一来源**。新增难度只改 `BoardSpec` 的 switch 与 `Difficulty` 枚举，不要在 UI 里散落尺寸常量。
- `CustomBoardConfig` 的行列范围 `5..40`、雷数上限 `rows*cols-9` 是业务约定，弹窗校验与逻辑层必须一致。

### 关键不变量

改动 `minesweeper_game.dart` 时必须维持：

1. `revealedCount` 只在 `_floodReveal` 中递增，且每格只加一次。
2. `flagCount` 与 `CellState.flagged` 的格子数严格一致——`cycleMark`（转入/转出 flagged）与 `toggleFlag` 都要成对维护。
3. 首点安全开启时，`_placeMines` 必须在首次有效 `reveal` 时以 `safeRow/safeCol` 调用，且只能调用一次（`_minesPlaced`）。
4. 失败路径（直接踩雷、和弦踩雷）都要调用 `_revealAllMines()`，保持雷区完整揭示。
5. 和弦只在「已翻开的数字格」且「周围旗数 == 数字」时生效；疑问格按未标记处理，可被和弦翻开。
6. `remainingMines` 允许为负（插旗数超过雷数），UI 不做截断，这是刻意行为。

### UI 约定

- 单击语义由 `InputMode` 决定，分发点集中在 `BoardWidget._onCellTap`；不要在 `CellWidget` 里做模式判断。
- 长按与鼠标右键语义相同，均调用 `cycleMark`（四态循环）；单击插旗走 `toggleFlag`（不进入疑问态）。
- 疑问格单击无作用，该限制在 UI 层（`_onCellTap`）实现，逻辑层不区分入口。
- 内置文案全部为中文（含 tooltip、SnackBar、对话框），新增文案保持中文，不加 emoji 除非与现有风格（如「踩雷了 💥」）一致。
- 主题只有深浅两套调色板，位于 `cell_widget.dart` 的 `_LightPalette` / `_DarkPalette`。新增颜色必须同时补齐两套，不要硬编码 `Colors.*` 到绘制逻辑里。

## 持久化键规范

所有 `SharedPreferences` 键必须以 `saolei.` 开头，新增键沿用现有命名风格：

- `saolei.theme.mode`
- `saolei.scores.<storageKey>`
- `saolei.custom.config`
- `saolei.custom.boards`

榜单键由 `BoardSpec.storageKey` 生成，不要手写字符串。成绩 JSON 使用短键 `s`（秒）/ `t`（ISO8601 时间），改动需同时更新 `ScoreEntry.toJson/fromJson` 与既有数据兼容性说明。

## 测试要求

- 修改 `lib/logic/` 必须新增或更新对应单测；逻辑层测试使用固定 `seed` 保证确定性。
- 修改输入交互（单击模式、长按/右键、疑问态）必须在 `test/input_mode_test.dart` 补交互测试。
- 修改排行榜行为必须在 `test/score_store_test.dart` 覆盖排序、Top 10 上限、独立榜单、序列化往返。
- 涉及随机布雷的断言不要依赖单次运行，使用多 `seed` 循环（现有测试用 100 个种子验证首点安全）。

## 提交前检查清单

1. `flutter analyze` 无新增问题。
2. `flutter test` 全绿。
3. 未在 `lib/logic/` 引入 Flutter 依赖。
4. 新增文案为中文，深浅两套主题都验证过。
5. 新增持久化键带 `saolei.` 前缀。

## 已知边界

- CI 见 `.github/workflows/build.yml`：**仅推送 `v*` tag（如 `v1.0.0`）时触发**，做六平台构建（android / ios / macos / linux / windows / web）并自动创建 Release 上传六端产物；日常提交与 PR 不触发，`workflow_dispatch` 可手动跑构建但不发 Release。**不跑** `flutter analyze` 与 `flutter test`。Flutter 版本锁定在 `env.FLUTTER_VERSION`（当前 3.44.6，与 `.metadata` 对齐），升级 Flutter 时同步改该变量；Android 需 JDK 17（AGP 9.0.1）、Linux 需 GTK 依赖，改动构建配置时一并核对。
- 无自定义 lint 规则（`analysis_options.yaml` 仅继承 `flutter_lints`）。
- 提交信息沿用仓库既有风格：`feat:` / `fix:` 前缀 + 中文描述。
- 新增 `lib/` 下文件时同步更新 `README.md` 的目录结构树。
