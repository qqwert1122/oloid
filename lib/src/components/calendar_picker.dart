import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:table_calendar/table_calendar.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';

/// 피커에서 확정한 날짜 또는 기간. 시간은 지정하지 않으면 null이다.
@immutable
class OloidCalendarSelection {
  const OloidCalendarSelection({
    required this.start,
    this.end,
    this.startTime,
    this.endTime,
  });

  final DateTime start;
  final DateTime? end;
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;

  DateTime get startDateTime => _combine(start, startTime);
  DateTime? get endDateTime => end == null ? null : _combine(end!, endTime);

  static DateTime _combine(DateTime date, TimeOfDay? time) => DateTime(
    date.year,
    date.month,
    date.day,
    time?.hour ?? 0,
    time?.minute ?? 0,
  );
}

/// MemoAid 스타일 캘린더. 두 날짜를 누르면 기간을 선택할 수 있다.
///
/// [showTimePicker]로 시간 줄을 표시한다. 기간 모드에서는 시작·종료 시간을
/// 각각 지정할 수 있다. 선택은 확인 버튼을 누를 때 [onConfirmed]로 전달된다.
class OloidCalendarPicker extends StatefulWidget {
  const OloidCalendarPicker({
    super.key,
    required this.onConfirmed,
    required this.onClose,
    this.initialDate,
    this.initialRange,
    this.initialTime,
    this.initialEndTime,
    this.firstDay,
    this.lastDay,
    this.rangeSelectionEnabled = false,
    this.allowSingleDateInRange = false,
    this.showTimePicker = false,
    this.noTimeLabel = '시간 없음',
    this.addTimeLabel = '시간 추가',
    this.removeTimeLabel = '시간 빼기',
  }) : assert(initialDate == null || initialRange == null),
       assert(initialRange == null || rangeSelectionEnabled);

  final ValueChanged<OloidCalendarSelection> onConfirmed;
  final VoidCallback onClose;
  final DateTime? initialDate;
  final DateTimeRange? initialRange;
  final TimeOfDay? initialTime;
  final TimeOfDay? initialEndTime;
  final DateTime? firstDay;
  final DateTime? lastDay;
  final bool rangeSelectionEnabled;

  /// 기간 모드에서도 날짜 하나만 선택한 채 확정할 수 있다.
  final bool allowSingleDateInRange;
  final bool showTimePicker;
  final String noTimeLabel;
  final String addTimeLabel;
  final String removeTimeLabel;

  /// 다이얼로그로 연다. 취소하면 null을 반환한다.
  static Future<OloidCalendarSelection?> show(
    BuildContext context, {
    DateTime? initialDate,
    DateTimeRange? initialRange,
    TimeOfDay? initialTime,
    TimeOfDay? initialEndTime,
    DateTime? firstDay,
    DateTime? lastDay,
    bool rangeSelectionEnabled = false,
    bool allowSingleDateInRange = false,
    bool showTimePicker = false,
    String noTimeLabel = '시간 없음',
    String addTimeLabel = '시간 추가',
    String removeTimeLabel = '시간 빼기',
  }) => showDialog<OloidCalendarSelection>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: OloidCalendarPicker(
            initialDate: initialDate,
            initialRange: initialRange,
            initialTime: initialTime,
            initialEndTime: initialEndTime,
            firstDay: firstDay,
            lastDay: lastDay,
            rangeSelectionEnabled: rangeSelectionEnabled,
            allowSingleDateInRange: allowSingleDateInRange,
            showTimePicker: showTimePicker,
            noTimeLabel: noTimeLabel,
            addTimeLabel: addTimeLabel,
            removeTimeLabel: removeTimeLabel,
            onClose: () => Navigator.of(context).pop(),
            onConfirmed: (value) => Navigator.of(context).pop(value),
          ),
        ),
      ),
    ),
  );

  @override
  State<OloidCalendarPicker> createState() => _OloidCalendarPickerState();
}

class _OloidCalendarPickerState extends State<OloidCalendarPicker> {
  late DateTime _first;
  late DateTime _last;
  late DateTime _focused;
  DateTime? _start;
  DateTime? _end;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  bool _editingEnd = false;
  bool _timeView = false;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(covariant OloidCalendarPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialDate != widget.initialDate ||
        oldWidget.initialRange != widget.initialRange ||
        oldWidget.initialTime != widget.initialTime ||
        oldWidget.initialEndTime != widget.initialEndTime ||
        oldWidget.firstDay != widget.firstDay ||
        oldWidget.lastDay != widget.lastDay ||
        oldWidget.rangeSelectionEnabled != widget.rangeSelectionEnabled ||
        oldWidget.showTimePicker != widget.showTimePicker) {
      _reset();
    }
  }

  DateTime _day(DateTime value) => DateUtils.dateOnly(value);
  DateTime _bounded(DateTime value) =>
      value.isBefore(_first) ? _first : (value.isAfter(_last) ? _last : value);

  void _reset() {
    _first = _day(widget.firstDay ?? DateTime(2020));
    _last = _day(widget.lastDay ?? DateTime(DateTime.now().year + 1, 12, 31));
    assert(!_last.isBefore(_first), 'lastDay must be on or after firstDay');
    _start = widget.initialRange?.start ?? widget.initialDate;
    _end = widget.rangeSelectionEnabled ? widget.initialRange?.end : null;
    if (_start != null) _start = _bounded(_day(_start!));
    if (_end != null) _end = _bounded(_day(_end!));
    _focused = _bounded(_start ?? _day(DateTime.now()));
    _startTime = widget.showTimePicker ? widget.initialTime : null;
    _endTime = widget.showTimePicker && widget.rangeSelectionEnabled
        ? widget.initialEndTime
        : null;
    _timeView = false;
    _editingEnd = false;
  }

  TimeOfDay? get _time => _editingEnd ? _endTime : _startTime;
  void _setTime(TimeOfDay? value) {
    if (_editingEnd) {
      _endTime = value;
    } else {
      _startTime = value;
    }
  }

  bool get _invalidTimeRange =>
      _start != null &&
      _end != null &&
      isSameDay(_start, _end) &&
      _startTime != null &&
      _endTime != null &&
      (_endTime!.hour * 60 + _endTime!.minute <
          _startTime!.hour * 60 + _startTime!.minute);

  bool get _canConfirm =>
      _start != null &&
      (!widget.rangeSelectionEnabled ||
          widget.allowSingleDateInRange ||
          _end != null) &&
      !_invalidTimeRange;

  void _selectDay(DateTime day, DateTime focused) {
    HapticFeedback.lightImpact();
    setState(() {
      _focused = focused;
      final picked = _day(day);
      if (!widget.rangeSelectionEnabled || _start == null || _end != null) {
        _start = picked;
        _end = null;
        _editingEnd = false;
      } else if (picked.isBefore(_start!)) {
        _end = _start;
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = OloidColors.of(context);
    final m = MaterialLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 8)],
      ),
      child: Material(
        color: c.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: c.textSecondary.withValues(alpha: 0.6)),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _circleButton(
                    FontAwesomeIcons.xmark,
                    m.closeButtonTooltip,
                    widget.onClose,
                  ),
                  Expanded(
                    child: Center(
                      child:
                          !_timeView &&
                              !DateUtils.isSameMonth(_focused, DateTime.now())
                          ? OutlinedButton(
                              onPressed: () => setState(
                                () => _focused = _bounded(_day(DateTime.now())),
                              ),
                              child: Text(m.currentDateLabel),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                  _circleButton(
                    FontAwesomeIcons.check,
                    m.okButtonLabel,
                    _canConfirm
                        ? () => widget.onConfirmed(
                            OloidCalendarSelection(
                              start: _start!,
                              end: _end,
                              startTime: _startTime,
                              endTime: _endTime,
                            ),
                          )
                        : null,
                    filled: true,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (_timeView) _buildTimePicker() else _buildCalendar(c, m),
              if (widget.showTimePicker) ...[
                const SizedBox(height: 6),
                if (widget.rangeSelectionEnabled)
                  Row(
                    children: [
                      _endpointButton(m.dateRangeStartLabel, false),
                      const SizedBox(width: 8),
                      _endpointButton(m.dateRangeEndLabel, true),
                    ],
                  ),
                _buildTimeRow(c, m),
                if (_invalidTimeRange)
                  Text(
                    m.invalidDateRangeLabel,
                    style: OloidTypography.caption.copyWith(color: c.danger),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar(OloidColors c, MaterialLocalizations m) {
    final normal = OloidTypography.body.copyWith(
      fontSize: 14,
      color: c.textPrimary,
    );
    final selected = normal.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w600,
    );
    final decoration = BoxDecoration(color: c.primary, shape: BoxShape.circle);
    return TableCalendar<void>(
      firstDay: _first,
      lastDay: _last,
      focusedDay: _focused,
      rowHeight: 38,
      daysOfWeekHeight: 26,
      sixWeekMonthsEnforced: true,
      // 탭 두 번을 직접 처리해 같은 날짜 두 번도 하루짜리 기간으로 고른다.
      rangeSelectionMode: RangeSelectionMode.disabled,
      selectedDayPredicate: (day) =>
          isSameDay(_start, day) || isSameDay(_end, day),
      rangeStartDay: widget.rangeSelectionEnabled ? _start : null,
      rangeEndDay: widget.rangeSelectionEnabled ? _end : null,
      onDaySelected: _selectDay,
      onPageChanged: (day) => setState(() => _focused = day),
      startingDayOfWeek:
          StartingDayOfWeek.values[(m.firstDayOfWeekIndex + 6) % 7],
      headerStyle: HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
        titleTextFormatter: (date, _) => m.formatMonthYear(date),
        titleTextStyle: OloidTypography.headline.copyWith(
          color: c.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        leftChevronIcon: FaIcon(
          FontAwesomeIcons.chevronLeft,
          size: 18,
          color: c.textPrimary,
        ),
        rightChevronIcon: FaIcon(
          FontAwesomeIcons.chevronRight,
          size: 18,
          color: c.textPrimary,
        ),
      ),
      calendarBuilders: CalendarBuilders<void>(
        dowBuilder: (context, day) => Center(
          child: Text(
            m.narrowWeekdays[day.weekday % 7],
            style: OloidTypography.caption.copyWith(
              color: c.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      calendarStyle: CalendarStyle(
        cellMargin: const EdgeInsets.all(3),
        cellPadding: EdgeInsets.zero,
        defaultTextStyle: normal,
        weekendTextStyle: normal,
        outsideTextStyle: normal.copyWith(
          color: c.textSecondary.withValues(alpha: 0.7),
        ),
        disabledTextStyle: normal.copyWith(
          color: c.textSecondary.withValues(alpha: 0.4),
        ),
        todayDecoration: const BoxDecoration(shape: BoxShape.circle),
        todayTextStyle: normal.copyWith(
          color: c.primary,
          fontWeight: FontWeight.w600,
        ),
        selectedDecoration: decoration,
        selectedTextStyle: selected,
        rangeStartDecoration: decoration,
        rangeEndDecoration: decoration,
        rangeStartTextStyle: selected,
        rangeEndTextStyle: selected,
        withinRangeTextStyle: normal,
        rangeHighlightColor: c.primary.withValues(alpha: 0.2),
      ),
    );
  }

  Widget _endpointButton(String label, bool end) => Expanded(
    child: TextButton(
      onPressed: end && _end == null
          ? null
          : () => setState(() {
              _editingEnd = end;
              _timeView = false;
            }),
      style: TextButton.styleFrom(
        backgroundColor: _editingEnd == end
            ? OloidColors.of(context).backgroundSecondary
            : null,
      ),
      child: Text(label),
    ),
  );

  Widget _buildTimePicker() {
    final time = _time ?? const TimeOfDay(hour: 9, minute: 0);
    return SizedBox(
      height: 220,
      child: CupertinoDatePicker(
        key: ValueKey(_editingEnd),
        mode: CupertinoDatePickerMode.time,
        minuteInterval: 1,
        use24hFormat: MediaQuery.of(context).alwaysUse24HourFormat,
        initialDateTime: DateTime(2000, 1, 1, time.hour, time.minute),
        onDateTimeChanged: (date) => setState(
          () => _setTime(TimeOfDay(hour: date.hour, minute: date.minute)),
        ),
      ),
    );
  }

  Widget _buildTimeRow(OloidColors c, MaterialLocalizations m) {
    final hasTime = _time != null;
    final color = hasTime ? c.textPrimary : c.textSecondary;
    return Row(
      children: [
        Expanded(
          child: TextButton.icon(
            style: TextButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
            ),
            onPressed: hasTime && !_timeView ? _openTime : null,
            icon: FaIcon(FontAwesomeIcons.clock, size: 16, color: color),
            label: Text(
              hasTime ? _time!.format(context) : widget.noTimeLabel,
              style: OloidTypography.body.copyWith(color: color),
            ),
          ),
        ),
        SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            tooltip: _timeView
                ? m.datePickerHelpText
                : hasTime
                ? widget.removeTimeLabel
                : widget.addTimeLabel,
            onPressed: () {
              HapticFeedback.lightImpact();
              if (_timeView) {
                setState(() => _timeView = false);
              } else if (hasTime) {
                setState(() => _setTime(null));
              } else {
                _openTime();
              }
            },
            icon: CustomPaint(
              painter: _DottedCirclePainter(color: c.textSecondary),
              child: SizedBox(
                width: 32,
                height: 32,
                child: FaIcon(
                  _timeView
                      ? FontAwesomeIcons.calendarDays
                      : hasTime
                      ? FontAwesomeIcons.xmark
                      : FontAwesomeIcons.plus,
                  size: 16,
                  color: c.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openTime() => setState(() {
    _setTime(_time ?? const TimeOfDay(hour: 9, minute: 0));
    _start ??= _bounded(_day(DateTime.now()));
    _timeView = true;
  });

  Widget _circleButton(
    FaIconData icon,
    String label,
    VoidCallback? onPressed, {
    bool filled = false,
  }) {
    final c = OloidColors.of(context);
    // OloidSheetButton과 같은 이유로 이름을 tooltip이 아니라 label로 알린다.
    return MergeSemantics(
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: IconButton(
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: filled ? c.primary : c.backgroundSecondary,
            disabledBackgroundColor: c.primary.withValues(alpha: 0.3),
            foregroundColor: filled ? c.onPrimary : c.textPrimary,
            disabledForegroundColor: Colors.white,
            fixedSize: const Size(42, 42),
            padding: const EdgeInsets.all(12),
          ),
          icon: FaIcon(icon, size: 18, semanticLabel: label),
        ),
      ),
    );
  }
}

class _DottedCirclePainter extends CustomPainter {
  const _DottedCirclePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const sweep = 2 * math.pi / 14;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = color;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - paint.strokeWidth / 2,
    );
    for (var i = 0; i < 14; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.5, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}
