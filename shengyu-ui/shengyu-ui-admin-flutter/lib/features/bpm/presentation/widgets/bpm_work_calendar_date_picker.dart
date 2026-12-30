import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/bpm/presentation/providers/bpm_providers.dart';

/// 与后端工作日历（法定节假日 / 调休补班 / 周末）联动的日期选择弹窗
Future<DateTime?> showBpmWorkCalendarDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _BpmWorkCalendarDatePickerDialog(
      initialDate: initialDate,
      firstDate: firstDate ?? DateTime(2000),
      lastDate: lastDate ?? DateTime(2100),
    ),
  );
}

class _BpmWorkCalendarDatePickerDialog extends ConsumerStatefulWidget {
  const _BpmWorkCalendarDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  ConsumerState<_BpmWorkCalendarDatePickerDialog> createState() =>
      _BpmWorkCalendarDatePickerDialogState();
}

class _BpmWorkCalendarDatePickerDialogState
    extends ConsumerState<_BpmWorkCalendarDatePickerDialog> {
  late DateTime _selectedDate;
  late DateTime _displayMonth;

  static const _weekLabels = ['一', '二', '三', '四', '五', '六', '日'];
  static const _weekdayNames = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

  @override
  void initState() {
    super.initState();
    _selectedDate = DateUtils.dateOnly(widget.initialDate);
    _displayMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool _isInRange(DateTime d) {
    final only = DateUtils.dateOnly(d);
    return !only.isBefore(DateUtils.dateOnly(widget.firstDate)) &&
        !only.isAfter(DateUtils.dateOnly(widget.lastDate));
  }

  void _prevMonth() {
    final prev = DateTime(_displayMonth.year, _displayMonth.month - 1);
    if (prev.year >= widget.firstDate.year) {
      setState(() => _displayMonth = prev);
    }
  }

  void _nextMonth() {
    final next = DateTime(_displayMonth.year, _displayMonth.month + 1);
    if (next.year <= widget.lastDate.year) {
      setState(() => _displayMonth = next);
    }
  }

  ({String label, Color color}) _describeDay(
    DateTime date,
    Map<String, dynamic> calMap,
  ) {
    final key = _fmtDate(date);
    final cfg = calMap[key];
    if (cfg != null) {
      if (cfg.dayType == 1) {
        final name = (cfg.name as String).isNotEmpty ? cfg.name as String : '法定节假日';
        return (label: '$name (休)', color: const Color(0xFFE5484D));
      }
      if (cfg.dayType == 2) {
        final name = (cfg.name as String).isNotEmpty ? cfg.name as String : '调休补班';
        return (label: '$name (班)', color: const Color(0xFF246BFD));
      }
    }
    if (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday) {
      return (label: '周末 (休)', color: Colors.grey);
    }
    return (label: '工作日', color: const Color(0xFF10B981));
  }

  @override
  Widget build(BuildContext context) {
    final calAsync = ref.watch(bpmWorkCalendarProvider(_displayMonth.year));
    final calMap = calAsync.valueOrNull ?? const {};
    final selCalAsync = _selectedDate.year == _displayMonth.year
        ? calAsync
        : ref.watch(bpmWorkCalendarProvider(_selectedDate.year));
    final selCalMap = selCalAsync.valueOrNull ?? const {};

    final surface = ThemeColors.surface(context);
    final textPrimary = ThemeColors.textPrimary(context);
    final textSecondary = ThemeColors.textSecondary(context);
    final divider = ThemeColors.divider(context);
    const primary = Color(0xFF246BFD);

    final firstOfMonth = DateTime(_displayMonth.year, _displayMonth.month, 1);
    final daysInMonth =
        DateUtils.getDaysInMonth(_displayMonth.year, _displayMonth.month);
    // Monday = 1 -> offset 0; Sunday = 7 -> offset 6
    final leadingBlanks = firstOfMonth.weekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final today = DateUtils.dateOnly(DateTime.now());
    final selectedDesc = _describeDay(_selectedDate, selCalMap);

    return Dialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // 顶部选中日期 + 工作日历状态摘要
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              color: primary.withValues(alpha: 0.08),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '选择日期（工作日历联动）',
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                        ),
                      ),
                      const Spacer(),
                      if (calAsync.isLoading)
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 1.5),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '${_selectedDate.month}月${_selectedDate.day}日 ${_weekdayNames[_selectedDate.weekday - 1]}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: selectedDesc.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          selectedDesc.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: selectedDesc.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // 月份切换条
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 22),
                    visualDensity: VisualDensity.compact,
                    onPressed: _prevMonth,
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '${_displayMonth.year}年${_displayMonth.month}月',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 22),
                    visualDensity: VisualDensity.compact,
                    onPressed: _nextMonth,
                  ),
                ],
              ),
            ),

            // 周一到周日表头
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Center(
                        child: Text(
                          _weekLabels[i],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: i >= 5
                                ? textSecondary.withValues(alpha: 0.7)
                                : textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // 日历网格
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 2,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (ctx, idx) {
                  final dayNum = idx - leadingBlanks + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return const SizedBox.shrink();
                  }
                  final cellDate = DateTime(
                      _displayMonth.year, _displayMonth.month, dayNum);
                  final enabled = _isInRange(cellDate);
                  final isSelected = DateUtils.isSameDay(cellDate, _selectedDate);
                  final isToday = DateUtils.isSameDay(cellDate, today);
                  final isWeekend = cellDate.weekday == DateTime.saturday ||
                      cellDate.weekday == DateTime.sunday;

                  final cfg = calMap[_fmtDate(cellDate)];
                  final isHoliday = cfg != null && cfg.dayType == 1;
                  final isWorkOverride = cfg != null && cfg.dayType == 2;

                  String? badgeText;
                  Color? badgeColor;
                  String? subLabel;
                  if (isHoliday) {
                    badgeText = '休';
                    badgeColor = const Color(0xFFE5484D);
                    final rawName = cfg.name.trim();
                    if (rawName.isNotEmpty) {
                      subLabel = rawName.length > 3
                          ? rawName.substring(0, 3)
                          : rawName;
                    }
                  } else if (isWorkOverride) {
                    badgeText = '班';
                    badgeColor = primary;
                    subLabel = '补班';
                  } else if (isWeekend) {
                    badgeText = '休';
                    badgeColor = textSecondary;
                  }

                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: enabled
                        ? () => setState(() => _selectedDate = cellDate)
                        : null,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? primary
                            : isHoliday
                                ? const Color(0xFFE5484D)
                                    .withValues(alpha: 0.08)
                                : isWorkOverride
                                    ? primary.withValues(alpha: 0.08)
                                    : null,
                        borderRadius: BorderRadius.circular(8),
                        border: !isSelected && isToday
                            ? Border.all(color: primary, width: 1)
                            : null,
                      ),
                      child: Stack(
                        children: [
                          if (badgeText != null)
                            Positioned(
                              top: 2,
                              right: 3,
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.9)
                                      : badgeColor,
                                ),
                              ),
                            ),
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$dayNum',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: !enabled
                                        ? textSecondary.withValues(alpha: 0.35)
                                        : isSelected
                                            ? Colors.white
                                            : isHoliday
                                                ? const Color(0xFFE5484D)
                                                : isWeekend && !isWorkOverride
                                                    ? textSecondary
                                                    : textPrimary,
                                  ),
                                ),
                                if (subLabel != null)
                                  Text(
                                    subLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 8,
                                      height: 1.05,
                                      color: isSelected
                                          ? Colors.white.withValues(alpha: 0.9)
                                          : badgeColor,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // 图例与底部操作（拆分为两行，避免窄屏/分屏水平溢出）
            Divider(height: 1, thickness: 0.6, color: divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '休',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFE5484D),
                        ),
                      ),
                      Text(' 节假日/周末',
                          style: TextStyle(fontSize: 11, color: textSecondary)),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '班',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                      Text(' 调休补班',
                          style: TextStyle(fontSize: 11, color: textSecondary)),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 10, 8),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () {
                      final now = DateUtils.dateOnly(DateTime.now());
                      if (_isInRange(now)) {
                        setState(() {
                          _selectedDate = now;
                          _displayMonth = DateTime(now.year, now.month);
                        });
                      }
                    },
                    child: const Text('今天'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => Navigator.of(context).pop(_selectedDate),
                    child: const Text('确定'),
                  ),
                ],
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }
}
