import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import '../providers/bpm_providers.dart';

/// 移动端流程表单原生底部日期/时间选择器（联动企业工作日历：节假日「休」、调休补班「班」、周末「休」）
class BpmWorkCalendarPickerSheet extends ConsumerStatefulWidget {
  const BpmWorkCalendarPickerSheet({
    super.key,
    required this.mode,
    this.initialValue,
    this.title,
    this.showWorkCalendar = true,
  });

  /// 'date' | 'datetime' | 'dates' | 'daterange' | 'time'
  final String mode;
  final dynamic initialValue;
  final String? title;
  final bool showWorkCalendar;

  /// 打开原生底部选择器，返回选中的值（unix 秒字符串 / 字符串列表 / HH:mm:ss），取消返回 null
  static Future<dynamic> show(
    BuildContext context, {
    required String mode,
    dynamic initialValue,
    String? title,
    bool showWorkCalendar = true,
  }) {
    return showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ThemeColors.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => BpmWorkCalendarPickerSheet(
        mode: mode,
        initialValue: initialValue,
        title: title,
        showWorkCalendar: showWorkCalendar,
      ),
    );
  }

  @override
  ConsumerState<BpmWorkCalendarPickerSheet> createState() =>
      _BpmWorkCalendarPickerSheetState();
}

class _BpmWorkCalendarPickerSheetState
    extends ConsumerState<BpmWorkCalendarPickerSheet> {
  late DateTime _displayMonth;
  DateTime? _selectedDate;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  final Set<String> _multiDates = <String>{};

  late int _hour;
  late int _minute;
  late int _second;

  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minCtrl;
  late FixedExtentScrollController _secCtrl;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _hour = now.hour;
    _minute = now.minute;
    _second = 0;

    if (widget.mode == 'time') {
      final parsed = _parseTime(widget.initialValue);
      if (parsed != null) {
        _hour = parsed.$1;
        _minute = parsed.$2;
        _second = parsed.$3;
      }
      _displayMonth = DateTime(now.year, now.month);
    } else if (widget.mode == 'dates') {
      final list = widget.initialValue is List
          ? (widget.initialValue as List)
          : const [];
      DateTime? first;
      for (final item in list) {
        final dt = _parseDateTime(item);
        if (dt != null) {
          first ??= dt;
          _multiDates.add(_dateKey(dt));
        }
      }
      final anchor = first ?? now;
      _displayMonth = DateTime(anchor.year, anchor.month);
    } else if (widget.mode == 'daterange') {
      final list = widget.initialValue is List
          ? (widget.initialValue as List)
          : const [];
      if (list.isNotEmpty) _rangeStart = _parseDateTime(list[0]);
      if (list.length > 1) _rangeEnd = _parseDateTime(list[1]);
      final anchor = _rangeStart ?? now;
      _displayMonth = DateTime(anchor.year, anchor.month);
    } else {
      final dt = _parseDateTime(
        widget.initialValue is List && (widget.initialValue as List).isNotEmpty
            ? (widget.initialValue as List).first
            : widget.initialValue,
      );
      if (dt != null) {
        _selectedDate = DateTime(dt.year, dt.month, dt.day);
        _hour = dt.hour;
        _minute = dt.minute;
        _second = dt.second;
      } else {
        _selectedDate = DateTime(now.year, now.month, now.day);
      }
      _displayMonth = DateTime(_selectedDate!.year, _selectedDate!.month);
    }

    _hourCtrl = FixedExtentScrollController(initialItem: _hour);
    _minCtrl = FixedExtentScrollController(initialItem: _minute);
    _secCtrl = FixedExtentScrollController(initialItem: _second);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minCtrl.dispose();
    _secCtrl.dispose();
    super.dispose();
  }

  static DateTime? _parseDateTime(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;
    final numVal = num.tryParse(str);
    if (numVal != null) {
      final ms = numVal > 1e12 ? numVal.toInt() : (numVal * 1000).toInt();
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return DateTime.tryParse(str);
  }

  static (int, int, int)? _parseTime(dynamic raw) {
    if (raw == null) return null;
    final parts = raw.toString().trim().split(':');
    if (parts.length < 2) return null;
    final h = (int.tryParse(parts[0]) ?? 0).clamp(0, 23);
    final m = (int.tryParse(parts[1]) ?? 0).clamp(0, 59);
    final s = parts.length > 2 ? (int.tryParse(parts[2]) ?? 0).clamp(0, 59) : 0;
    return (h, m, s);
  }

  static String _dateKey(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  void _shiftMonth(int delta) {
    setState(() {
      _displayMonth = DateTime(_displayMonth.year, _displayMonth.month + delta);
    });
  }

  void _jumpToday() {
    final now = DateTime.now();
    setState(() {
      _displayMonth = DateTime(now.year, now.month);
      if (widget.mode == 'date' || widget.mode == 'datetime') {
        _selectedDate = DateTime(now.year, now.month, now.day);
      }
      if (widget.mode == 'time' || widget.mode == 'datetime') {
        _hour = now.hour;
        _minute = now.minute;
        _second = now.second;
        _hourCtrl.jumpToItem(_hour);
        _minCtrl.jumpToItem(_minute);
        _secCtrl.jumpToItem(_second);
      }
    });
  }

  void _onTapDay(DateTime day) {
    setState(() {
      if (widget.mode == 'dates') {
        final key = _dateKey(day);
        if (_multiDates.contains(key)) {
          _multiDates.remove(key);
        } else {
          _multiDates.add(key);
        }
      } else if (widget.mode == 'daterange') {
        if (_rangeStart == null || (_rangeStart != null && _rangeEnd != null)) {
          _rangeStart = day;
          _rangeEnd = null;
        } else if (day.isBefore(_rangeStart!)) {
          _rangeEnd = _rangeStart;
          _rangeStart = day;
        } else {
          _rangeEnd = day;
        }
      } else {
        _selectedDate = day;
      }
    });
  }

  void _confirm() {
    if (widget.mode == 'time') {
      Navigator.of(context).pop('${_two(_hour)}:${_two(_minute)}:${_two(_second)}');
      return;
    }
    if (widget.mode == 'dates') {
      final sorted = _multiDates.toList()..sort();
      final out = sorted
          .map((k) => DateTime.parse(k).millisecondsSinceEpoch ~/ 1000)
          .map((s) => s.toString())
          .toList();
      Navigator.of(context).pop(out);
      return;
    }
    if (widget.mode == 'daterange') {
      if (_rangeStart == null) {
        Navigator.of(context).pop(const <String>[]);
        return;
      }
      final end = _rangeEnd ?? _rangeStart!;
      Navigator.of(context).pop(<String>[
        (DateTime(_rangeStart!.year, _rangeStart!.month, _rangeStart!.day)
                    .millisecondsSinceEpoch ~/
                1000)
            .toString(),
        (DateTime(end.year, end.month, end.day).millisecondsSinceEpoch ~/ 1000)
            .toString(),
      ]);
      return;
    }
    final d = _selectedDate ?? DateTime.now();
    final full = widget.mode == 'datetime'
        ? DateTime(d.year, d.month, d.day, _hour, _minute, _second)
        : DateTime(d.year, d.month, d.day);
    Navigator.of(context).pop((full.millisecondsSinceEpoch ~/ 1000).toString());
  }

  ({String tag, Color color, String label})? _dayWorkMeta(
    DateTime day,
    Map<String, ({int dayType, String name})> calMap,
  ) {
    if (!widget.showWorkCalendar) return null;
    final cfg = calMap[_dateKey(day)];
    if (cfg != null) {
      if (cfg.dayType == 1) {
        return (
          tag: '休',
          color: const Color(0xFFE5484D),
          label: cfg.name.isNotEmpty ? '${cfg.name}（休）' : '法定节假日（休）',
        );
      }
      if (cfg.dayType == 2) {
        return (
          tag: '班',
          color: const Color(0xFF246BFD),
          label: cfg.name.isNotEmpty ? '${cfg.name}（班）' : '调休补班（班）',
        );
      }
    }
    if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
      return (
        tag: '休',
        color: const Color(0xFF94A3B8),
        label: '周末（休）',
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final calMap = widget.showWorkCalendar && widget.mode != 'time'
        ? ref.watch(bpmWorkCalendarProvider(_displayMonth.year)).valueOrNull ??
            const <String, ({int dayType, String name})>{}
        : const <String, ({int dayType, String name})>{};

    final titleText = widget.title?.trim().isNotEmpty == true
        ? widget.title!.trim()
        : switch (widget.mode) {
            'time' => '选择时间',
            'datetime' => '选择日期时间',
            'dates' => '选择多个日期',
            'daterange' => '选择日期范围',
            _ => '选择日期',
          };

    final statusMeta = widget.mode == 'date' || widget.mode == 'datetime'
        ? (_selectedDate != null ? _dayWorkMeta(_selectedDate!, calMap) : null)
        : null;

    final primaryColor = Theme.of(context).colorScheme.primary;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('取消'),
                ),
                Expanded(
                  child: Text(
                    titleText,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: ThemeColors.textPrimary(context),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _jumpToday,
                  child: Text(widget.mode == 'time' ? '此刻' : '今天'),
                ),
                FilledButton(
                  onPressed: _confirm,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    minimumSize: const Size(0, 34),
                  ),
                  child: const Text('确定'),
                ),
              ],
            ),
            if (widget.mode != 'time') ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => _shiftMonth(-1),
                  ),
                  Text(
                    '${_displayMonth.year}年${_two(_displayMonth.month)}月',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: ThemeColors.textPrimary(context),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => _shiftMonth(1),
                  ),
                ],
              ),
              const Row(
                children: [
                  _WeekHeader('日'),
                  _WeekHeader('一'),
                  _WeekHeader('二'),
                  _WeekHeader('三'),
                  _WeekHeader('四'),
                  _WeekHeader('五'),
                  _WeekHeader('六'),
                ],
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onHorizontalDragEnd: (details) {
                  final v = details.primaryVelocity ?? 0;
                  if (v < -250) _shiftMonth(1);
                  if (v > 250) _shiftMonth(-1);
                },
                child: _buildMonthGrid(calMap),
              ),
              if (statusMeta != null || _selectedDate != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_selectedDate != null)
                        Text(
                          _dateKey(_selectedDate!),
                          style: TextStyle(
                            fontSize: 12,
                            color: ThemeColors.textSecondary(context),
                          ),
                        ),
                      if (statusMeta != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusMeta.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            statusMeta.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: statusMeta.color,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
            if (widget.mode == 'time' || widget.mode == 'datetime') ...[
              const SizedBox(height: 8),
              SizedBox(
                height: widget.mode == 'time' ? 190 : 128,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _buildWheel(
                            controller: _hourCtrl,
                            count: 24,
                            suffix: '时',
                            selected: _hour,
                            onChanged: (v) => setState(() => _hour = v),
                          ),
                        ),
                        Expanded(
                          child: _buildWheel(
                            controller: _minCtrl,
                            count: 60,
                            suffix: '分',
                            selected: _minute,
                            onChanged: (v) => setState(() => _minute = v),
                          ),
                        ),
                        Expanded(
                          child: _buildWheel(
                            controller: _secCtrl,
                            count: 60,
                            suffix: '秒',
                            selected: _second,
                            onChanged: (v) => setState(() => _second = v),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWheel({
    required FixedExtentScrollController controller,
    required int count,
    required String suffix,
    required int selected,
    required ValueChanged<int> onChanged,
  }) {
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: 36,
      perspective: 0.004,
      diameterRatio: 1.4,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: onChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: count,
        builder: (ctx, idx) {
          final isSel = idx == selected;
          return Center(
            child: Text(
              '${_two(idx)}$suffix',
              style: TextStyle(
                fontSize: isSel ? 16 : 14,
                fontWeight: isSel ? FontWeight.w600 : FontWeight.normal,
                color: isSel
                    ? Theme.of(ctx).colorScheme.primary
                    : ThemeColors.textSecondary(ctx),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthGrid(Map<String, ({int dayType, String name})> calMap) {
    final firstDay = DateTime(_displayMonth.year, _displayMonth.month, 1);
    final daysInMonth =
        DateTime(_displayMonth.year, _displayMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday % 7; // Sunday = 0
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final today = DateTime.now();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalCells,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1.08,
      ),
      itemBuilder: (ctx, index) {
        final dayNum = index - leadingBlanks + 1;
        if (dayNum < 1 || dayNum > daysInMonth) {
          return const SizedBox.shrink();
        }
        final day = DateTime(_displayMonth.year, _displayMonth.month, dayNum);
        final key = _dateKey(day);
        final isToday = day.year == today.year &&
            day.month == today.month &&
            day.day == today.day;

        bool isSelected = false;
        bool inRange = false;
        if (widget.mode == 'dates') {
          isSelected = _multiDates.contains(key);
        } else if (widget.mode == 'daterange') {
          final startKey = _rangeStart != null ? _dateKey(_rangeStart!) : null;
          final endKey = _rangeEnd != null ? _dateKey(_rangeEnd!) : null;
          isSelected = key == startKey || key == endKey;
          if (_rangeStart != null && _rangeEnd != null) {
            inRange = day.isAfter(_rangeStart!) && day.isBefore(_rangeEnd!);
          }
        } else if (_selectedDate != null) {
          isSelected = key == _dateKey(_selectedDate!);
        }

        final meta = _dayWorkMeta(day, calMap);

        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _onTapDay(day),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isSelected
                  ? Theme.of(ctx).colorScheme.primary
                  : inRange
                      ? Theme.of(ctx).colorScheme.primary.withValues(alpha: 0.14)
                      : isToday
                          ? Theme.of(ctx).colorScheme.primary.withValues(alpha: 0.08)
                          : null,
              borderRadius: BorderRadius.circular(10),
              border: isToday && !isSelected
                  ? Border.all(
                      color: Theme.of(ctx)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.5),
                    )
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$dayNum',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight:
                        isSelected || isToday ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : isToday
                            ? Theme.of(ctx).colorScheme.primary
                            : ThemeColors.textPrimary(ctx),
                  ),
                ),
                if (meta != null)
                  Text(
                    meta.tag,
                    style: TextStyle(
                      fontSize: 9,
                      height: 1.1,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.9)
                          : meta.color,
                    ),
                  )
                else if (isToday)
                  Text(
                    '今',
                    style: TextStyle(
                      fontSize: 9,
                      height: 1.1,
                      color: isSelected
                          ? Colors.white
                          : Theme.of(ctx).colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WeekHeader extends StatelessWidget {
  const _WeekHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: ThemeColors.textSecondary(context),
            ),
          ),
        ),
      ),
    );
  }
}
