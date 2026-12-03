# 扫雷 (saolei)

一个用 Flutter 实现的扫雷游戏，支持移动端触摸、桌面鼠标与 Web 三套操作习惯，全中文界面，含深浅色主题与本地排行榜。

## 功能特性

### 游戏玩法

- **5 档难度**：初级 9×9（10 雷）、中级 16×16（40 雷）、高级 16×30（99 雷）、高级 30×16（99 雷）、自定义
- **自定义棋盘**：行列范围 5–40，雷数上限为 `rows × cols - 9`（至少保留 9 格安全区）
- **首次点击安全**：默认开启，可在设置中关闭。开启后延迟到首次点击才布雷，并排除首点所在格，保证第一步不会踩雷
- **空白自动扩散**：翻开空白格时以 BFS 队列扩散周边区域
- **和弦快开**：翻开已揭示的数字格，当其周围旗数等于该数字时，一次揭开周围所有未标记格（踩中雷则判负）
- **三种标记状态**：隐藏 → 插旗 → 疑问 → 隐藏，长按/右键循环切换
- **单击模式切换**：棋盘下方滑块可在「单击挖雷 / 单击插旗」间切换，支持点击图标与左右滑动两种手势
- **胜负判定**：翻开所有非雷格即胜利；踩雷则完整揭示雷区，插过旗的雷以专属底色叠加显示

### 辅助与记录

- **计时器**：首次操作启动，终局停止
- **剩余雷数**：`总雷数 - 已插旗数` 实时显示
- **本地排行榜**：每个榜单升序保留最快 10 条，按难度独立成榜；自定义棋盘按「尺寸 + 雷数」单独建榜，自定义榜单有二级页签
- **胜利庆祝**：随机弹出 4 种风格的动画庆祝画面，并显示用时与排名
- **主题切换**：跟随系统 → 白天 → 黑夜三态循环，选择持久化到本地
- **游戏规则页**：内置中文规则说明
- **Web 端适配**：启动时屏蔽浏览器右键菜单，把右键释放给棋盘插旗

## 环境要求

- Flutter SDK（Dart SDK `^3.12.2`）
- 支持 Android / iOS / Web / Windows / Linux / macOS（各平台目录均已生成）

## 快速开始

```bash
# 安装依赖
flutter pub get

# 运行（示例：Chrome）
flutter run -d chrome

# 运行（示例：Windows 桌面）
flutter run -d windows

# 静态分析
flutter analyze

# 运行全部测试
flutter test

# 构建
flutter build apk        # Android
flutter build web        # Web
flutter build windows    # Windows
```

## 操作说明

| 操作 | 效果 |
| --- | --- |
| 单击（挖雷模式） | 翻开格子 |
| 单击（插旗模式） | 插旗 / 取消插旗 |
| 单击已翻开的数字格 | 和弦快开 |
| 长按 / 鼠标右键 | 隐藏 → 插旗 → 疑问 → 隐藏 循环 |
| 单击疑问格 | 无作用（只能用长按/右键继续切换） |
| 棋盘下方滑块 | 切换「挖雷 / 插旗」单击语义 |

## 项目结构

```
lib/
├── main.dart                  # 应用入口：主题模式恢复与循环切换、MaterialApp
├── logic/                     # 纯 Dart 游戏核心（无 Flutter 依赖，可单测）
│   ├── models.dart            # Cell / CellState / Difficulty / BoardSpec / CustomBoardConfig / InputMode
│   ├── minesweeper_game.dart  # MinesweeperGame：布雷、翻开、扩散、标记、和弦、胜负判定
│   ├── game_settings.dart     # GameSettings：首点安全开关
│   └── score_store.dart       # ScoreEntry / ScoreStore：排行榜读写、Top 10 裁剪
└── ui/                        # Flutter 界面层
    ├── game_page.dart         # 主页面：持有游戏实例、计时器、难度切换、成绩提交
    ├── board_widget.dart      # 棋盘网格：自适应格子尺寸、超界双向滚动、事件分发
    ├── cell_widget.dart       # 单格绘制：五种状态 + 深浅两套调色板 + 数字着色
    ├── input_mode_switch.dart # 「挖雷/插旗」滑块与自绘铲子图标
    ├── settings_dialog.dart   # 游戏设置弹窗（首次点击安全）
    ├── custom_board_dialog.dart # 自定义棋盘弹窗（行/列/雷数校验）
    ├── win_dialog.dart        # 胜利庆祝弹窗（4 种随机风格 + 动画）
    ├── leaderboard_page.dart  # 排行榜页（按难度 Tab + 自定义二级页签）
    └── rules_page.dart        # 规则说明页
test/
├── widget_test.dart           # MinesweeperGame 核心逻辑测试
├── input_mode_test.dart       # 鼠标右键、模式切换、疑问标记等交互测试
└── score_store_test.dart      # 排行榜排序 / 上限 / 序列化测试
```

## 架构说明

- **逻辑与界面分离**：`lib/logic/` 不 import Flutter，全部可脱离 Widget 树单测；`lib/ui/` 只负责绘制与事件转发。
- **单一规格来源**：`BoardSpec` 统一决定行数、列数、雷数与排行榜存储键，新增难度只改这里。
- **状态管理**：`GamePage` 是唯一状态持有者，游戏事件回调后 `setState` 重建；无第三方状态管理库。
- **依赖极简**：运行时依赖仅 `shared_preferences`（持久化）与 `cupertino_icons`。

## 本地持久化

均通过 `SharedPreferences` 存储，键名统一以 `saolei.` 开头：

| 键 | 内容 |
| --- | --- |
| `saolei.theme.mode` | 主题模式（`system` / `light` / `dark`） |
| `saolei.scores.<storageKey>` | 对应榜单的 JSON 成绩数组（固定档位键为难度名，自定义为 `custom_{rows}x{cols}_{mines}`） |
| `saolei.custom.config` | 最近一次自定义棋盘参数（`"行,列,雷"`） |
| `saolei.custom.boards` | 使用过的自定义棋盘列表（按首次使用顺序去重） |

## 测试

```bash
flutter test
```

测试覆盖布雷与首点安全（含 100 个随机种子的首点必不踩雷断言）、踩雷判负与雷区揭示、空白扩散、标记状态机、和弦、胜利判定、排行榜排序与 Top 10 裁剪、JSON 序列化往返，以及鼠标右键/模式切换等交互行为。

## 协作与 AI 辅助

面向 AI 编码代理的项目约定见 [AGENTS.md](AGENTS.md)。