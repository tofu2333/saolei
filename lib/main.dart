import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ui/game_page.dart';

/// 主题模式持久化键
const _kThemeModeKey = 'saolei.theme.mode';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web：屏蔽浏览器右键菜单，让右键可用于棋盘插旗
  if (kIsWeb) {
    await BrowserContextMenu.disableContextMenu();
  }
  final prefs = await SharedPreferences.getInstance();
  // 默认跟随系统；读不到或值非法时同样回落到跟随系统
  final mode = ThemeMode.values.firstWhere(
    (m) => m.name == prefs.getString(_kThemeModeKey),
    orElse: () => ThemeMode.system,
  );
  runApp(MyApp(initialMode: mode));
}

class MyApp extends StatefulWidget {
  /// 启动时恢复的主题模式，默认跟随系统
  final ThemeMode initialMode;

  const MyApp({super.key, this.initialMode = ThemeMode.system});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late ThemeMode _mode;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  /// 跟随系统 → 白天 → 黑夜 → 跟随系统，并持久化选择
  Future<void> _setTheme(ThemeMode next) async {
    setState(() => _mode = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeModeKey, next.name);
  }

  /// 单击循环：跟随系统 → 白天 → 黑夜 → 跟随系统
  void _cycleTheme() {
    _setTheme(switch (_mode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '扫雷',
      themeMode: _mode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B7DD8),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFEEF2F8),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C9BD2),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF141A24),
      ),
      home: GamePage(
        themeMode: _mode,
        onCycleTheme: _cycleTheme,
      ),
    );
  }
}