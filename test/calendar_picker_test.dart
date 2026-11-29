import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oloid/oloid.dart';
import 'package:table_calendar/table_calendar.dart';

void main() {
  final first = DateTime(2026, 4, 1);
  final last = DateTime(2026, 5, 31);
  Widget app({
    bool range = false,
    bool time = false,
    DateTimeRange? initialRange,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    ValueChanged<OloidCalendarSelection>? onConfirmed,
  }) =>
      MaterialApp(
          theme: OloidTheme.light(),
          home: Scaffold(
            body: Center(
                child: SizedBox(
                    width: 360,
                    child: OloidCalendarPicker(
                      firstDay: first,
                      lastDay: last,
                      initialDate: initialRange == null ? first : null,
                      initialRange: initialRange,
                      initialTime: startTime,
                      initialEndTime: endTime,
                      rangeSelectionEnabled: range,
                      showTimePicker: time,
                      onClose: () {},
                      onConfirmed: onConfirmed ?? (_) {},
                    ))),
          ));

  Future<void> pick(WidgetTester tester, int day) async {
    await tester.tap(find.text('$day').first);
    await tester.pumpAndSettle();
  }

  IconButton confirm(WidgetTester tester) => tester
      .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.check_rounded));

  testWidgets(
      'without initial selection two taps are required; disabled days ignored',
      (tester) async {
    OloidCalendarSelection? result;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
      child: SizedBox(
          width: 360,
          child: OloidCalendarPicker(
            firstDay: first,
            lastDay: DateTime(2026, 4, 30),
            rangeSelectionEnabled: true,
            onClose: () {},
            onConfirmed: (value) => result = value,
          )),
    ))));
    expect(confirm(tester).onPressed, isNull);
    await pick(tester, 31); // March 31 is outside selectable bounds.
    expect(confirm(tester).onPressed, isNull);
    await pick(tester, 10);
    expect(confirm(tester).onPressed, isNull);
    await pick(tester, 20);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check_rounded));
    expect(result!.start, DateTime(2026, 4, 10));
    expect(result!.end, DateTime(2026, 4, 20));
  });

  testWidgets('single date is confirmed only after confirmation; time hidden',
      (tester) async {
    OloidCalendarSelection? result;
    await tester.pumpWidget(app(onConfirmed: (value) => result = value));
    await pick(tester, 12);
    expect(result, isNull);
    expect(find.byTooltip('시간 추가'), findsNothing);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check_rounded));
    expect(result!.start, DateTime(2026, 4, 12));
    expect(result!.end, isNull);
    expect(result!.startTime, isNull);
  });

  testWidgets(
      'reverse range, identical endpoint styles, third tap starts again',
      (tester) async {
    OloidCalendarSelection? result;
    await tester
        .pumpWidget(app(range: true, onConfirmed: (value) => result = value));
    await pick(tester, 20); // Complete the seeded start first.
    await pick(tester, 20); // Start a fresh range.
    expect(confirm(tester).onPressed, isNull);
    await pick(tester, 10);
    final calendar =
        tester.widget<TableCalendar<void>>(find.byType(TableCalendar<void>));
    expect(calendar.rangeStartDay, DateTime(2026, 4, 10));
    expect(calendar.rangeEndDay, DateTime(2026, 4, 20));
    expect(calendar.calendarStyle.selectedDecoration,
        calendar.calendarStyle.rangeStartDecoration);
    expect(calendar.calendarStyle.rangeStartDecoration,
        calendar.calendarStyle.rangeEndDecoration);
    expect(calendar.calendarStyle.rangeHighlightColor,
        OloidColors.light().primary.withValues(alpha: 0.2));
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check_rounded));
    expect(result!.start, DateTime(2026, 4, 10));
    expect(result!.end, DateTime(2026, 4, 20));
    await pick(tester, 25);
    expect(confirm(tester).onPressed, isNull);
  });

  testWidgets('same day selected twice creates a one-day range',
      (tester) async {
    OloidCalendarSelection? result;
    await tester
        .pumpWidget(app(range: true, onConfirmed: (value) => result = value));
    await pick(tester, 10); // Complete the seeded start.
    await pick(tester, 10);
    await pick(tester, 10);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check_rounded));
    expect(result!.start, result!.end);
  });

  testWidgets('range can cross month boundary', (tester) async {
    OloidCalendarSelection? result;
    await tester
        .pumpWidget(app(range: true, onConfirmed: (value) => result = value));
    await pick(tester, 28); // Complete the seeded start.
    await pick(tester, 28);
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    await pick(tester, 10);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check_rounded));
    expect(result!.start, DateTime(2026, 4, 28));
    expect(result!.end, DateTime(2026, 5, 10));
  });

  testWidgets('time can be added, edited, returned to calendar and removed',
      (tester) async {
    OloidCalendarSelection? result;
    await tester
        .pumpWidget(app(time: true, onConfirmed: (value) => result = value));
    await tester.tap(find.byTooltip('시간 추가'));
    await tester.pumpAndSettle();
    final picker =
        tester.widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker));
    picker.onDateTimeChanged(DateTime(2000, 1, 1, 14, 23));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.calendar_month_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check_rounded));
    expect(result!.startTime, const TimeOfDay(hour: 14, minute: 23));
    await tester.tap(find.byTooltip('시간 빼기'));
    await tester.pump();
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check_rounded));
    expect(result!.startTime, isNull);
  });

  testWidgets(
      'range times are independent and same-day reverse time is blocked',
      (tester) async {
    OloidCalendarSelection? result;
    await tester.pumpWidget(app(
      range: true,
      time: true,
      initialRange: DateTimeRange(start: first, end: first),
      startTime: const TimeOfDay(hour: 14, minute: 0),
      endTime: const TimeOfDay(hour: 13, minute: 0),
      onConfirmed: (value) => result = value,
    ));
    expect(confirm(tester).onPressed, isNull);
    await tester.tap(find.text('End Date'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.schedule_rounded));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
        .onDateTimeChanged(DateTime(2000, 1, 1, 15, 0));
    await tester.pump();
    await tester.tap(find.widgetWithIcon(IconButton, Icons.check_rounded));
    expect(result!.startTime, const TimeOfDay(hour: 14, minute: 0));
    expect(result!.endTime, const TimeOfDay(hour: 15, minute: 0));
  });

  testWidgets('dialog cancel returns null on a small screen', (tester) async {
    tester.view.physicalSize = const Size(320, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    OloidCalendarSelection? result;
    var finished = false;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () async {
                        result = await OloidCalendarPicker.show(context,
                            initialDate: first,
                            showTimePicker: true,
                            rangeSelectionEnabled: true);
                        finished = true;
                      },
                      child: const Text('open')),
                ))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(finished, isTrue);
    expect(result, isNull);
  });
}
