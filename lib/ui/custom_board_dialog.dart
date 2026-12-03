import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/models.dart';

/// 自定义棋盘弹窗：输入行/列/雷数，返回新配置；取消返回 null
Future<CustomBoardConfig?> showCustomBoardDialog(
  BuildContext context,
  CustomBoardConfig current,
) {
  return showDialog<CustomBoardConfig>(
    context: context,
    builder: (context) => _CustomBoardDialog(initial: current),
  );
}

class _CustomBoardDialog extends StatefulWidget {
  final CustomBoardConfig initial;

  const _CustomBoardDialog({required this.initial});

  @override
  State<_CustomBoardDialog> createState() => _CustomBoardDialogState();
}

class _CustomBoardDialogState extends State<_CustomBoardDialog> {
  late final TextEditingController _rows;
  late final TextEditingController _cols;
  late final TextEditingController _mines;
  String? _error;

  @override
  void initState() {
    super.initState();
    _rows = TextEditingController(text: '${widget.initial.rows}');
    _cols = TextEditingController(text: '${widget.initial.cols}');
    _mines = TextEditingController(text: '${widget.initial.mines}');
  }

  @override
  void dispose() {
    _rows.dispose();
    _cols.dispose();
    _mines.dispose();
    super.dispose();
  }

  int? _parse(TextEditingController c) => int.tryParse(c.text.trim());

  void _apply() {
    final rows = _parse(_rows);
    final cols = _parse(_cols);
    final mines = _parse(_mines);
    if (rows == null || cols == null || mines == null) {
      setState(() => _error = '请输入有效的数字');
      return;
    }
    if (rows < CustomBoardConfig.minSide ||
        rows > CustomBoardConfig.maxSide ||
        cols < CustomBoardConfig.minSide ||
        cols > CustomBoardConfig.maxSide) {
      setState(() => _error =
          '行/列需在 ${CustomBoardConfig.minSide}~${CustomBoardConfig.maxSide} 之间');
      return;
    }
    final maxMines = rows * cols - 9;
    if (mines < 1 || mines > maxMines) {
      setState(() => _error = '雷数需在 1~$maxMines 之间');
      return;
    }
    Navigator.pop(
      context,
      CustomBoardConfig(rows: rows, cols: cols, mines: mines),
    );
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('自定义棋盘'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: _numberField(label: '行数', controller: _rows)),
                const SizedBox(width: 12),
                Expanded(child: _numberField(label: '列数', controller: _cols)),
              ],
            ),
            const SizedBox(height: 12),
            _numberField(label: '雷数', controller: _mines),
            const SizedBox(height: 8),
            Text(
              '行列 ${CustomBoardConfig.minSide}~${CustomBoardConfig.maxSide}，'
              '雷数至少比格子少 9',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _apply, child: const Text('开始')),
      ],
    );
  }
}