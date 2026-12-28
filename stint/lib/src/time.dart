part of '../stint_styled.dart';

/// The hours of a week, and what they went into.
class _TimePage extends StatelessWidget {
  const _TimePage({required this.host});

  final _WorkspaceState host;

  @override
  Widget build(BuildContext context) {
    final c = host.c, words = host.w, view = c.timeView;
    return _Page(
      title: words.time,
      actions: [
        if (!context.isPhone)
          StyledButton.secondary(
            icon: const Icon(LucideIcons.plus),
            onPressed: host.addTime,
            child: Text(words.addEntry),
          ),
        ?host.searchAct,
      ],
      tabs: _Views(
        StudioViews(
          label: words.time,
          names: [for (final view in TimeView.values) words.timeView(view)],
          open: view.index,
          onChanged: (index) => c.showTime(TimeView.values[index]),
        ),
      ),
      body: WhenReady(
        host,
        builder: (context) => LayoutBuilder(
          builder: (context, constraints) {
            final isWide = _lettersIn(context, constraints) >= 760;
            final week = _WeekCard(), days = _EntryDays();
            return _Stack([
              _WeekLine(),
              switch (view) {
                TimeView.report => WeekReport(c.week, wide: isWide),
                TimeView.timesheet when isWide => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 28,
                  children: [
                    Expanded(flex: 5, child: week),
                    Expanded(flex: 7, child: days),
                  ],
                ),
                TimeView.timesheet => _Stack([week, days]),
              },
            ]);
          },
        ),
      ),
    );
  }
}

/// The week that is open, and how to get to the ones before and after it.
class _WeekLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.crew.c, words = c.words;
    return Row(
      spacing: 4,
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: context.kit.swap(
              words.weekRange(c.week),
              (context, week) => _Heading(week, size: 20),
            ),
          ),
        ),
        const SizedBox(width: 4),
        _SignButton(
          LucideIcons.chevronLeftDir,
          label: words.previousWeek,
          onPressed: () => c.shiftWeek(-1),
        ),
        _SignButton(
          LucideIcons.chevronRightDir,
          label: words.nextWeek,
          onPressed: () => c.shiftWeek(1),
        ),
      ],
    );
  }
}

/// The hours of the week and its goal, and a bar for each day.
class _WeekCard extends StatefulWidget {
  @override
  State<_WeekCard> createState() => _WeekCardState();
}

class _WeekCardState extends State<_WeekCard> {
  /// The day whose bar somebody has pressed, and the week it belongs to.
  (DateTime, int)? _pressed;

  @override
  Widget build(BuildContext context) {
    final c = context.crew.c, words = c.words;
    final kit = context.kit, text = kit.text(context);
    final week = c.week, days = c.dailyMinutes(week);
    final total = c.totalMinutes(week), target = c.settings.weekTarget;
    final day = switch (_pressed) {
      (final pressedWeek, final day) when pressedWeek == week => day,
      _ when week == mondayOf(studyToday) => studyToday.weekday - 1,
      _ => days.indexOf(days.reduce(max)),
    };
    String nameOf(int day) => words.weekday(addDays(week, day));
    return StyledCard(
      style: const Style(padding: EdgeInsets.all(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(words.weekTotal, style: text.quiet),
                StyledCounter(
                  total,
                  format: (minutes) => words.duration(minutes.round()),
                  style: Style(
                    textStyle: text.title.merge(_digits).copyWith(fontSize: 30),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          StyledProgressBar(
            value: target == 0 ? 0 : (total / target).clamp(0.0, 1.0),
            semanticLabel: words.ofTarget(total, target),
          ),
          const SizedBox(height: 8),
          Facts([
            '${words.weekTarget} ${words.duration(target)}',
            words.toTarget(total, target),
          ]),
          const SizedBox(height: 24),
          kit.swap(
            '${nameOf(day)}${words.dot}${words.duration(days[day])}',
            (context, reading) => Text(reading, style: text.row),
          ),
          const SizedBox(height: 14),
          _DayBars(
            label: words.logged,
            names: [
              for (var day = 0; day < 7; day++)
                words.weekdayShort(addDays(week, day)),
            ],
            minutes: days,
            chosen: day,
            readingOf: (day) => '${nameOf(day)} ${words.duration(days[day])}',
            onChosen: (day) => setState(() => _pressed = (week, day)),
          ),
        ],
      ),
    );
  }
}

/// A bar for each day of a week. They get longer and shorter when another week
/// comes.
class _DayBars extends StatelessWidget {
  const _DayBars({
    required this.label,
    required this.names,
    required this.minutes,
    required this.chosen,
    this.readingOf,
    this.onChosen,
  });

  /// What a screen reader says about all of them.
  final String label;

  final List<String> names;
  final List<int> minutes;

  /// The day that stands out.
  final int chosen;

  /// What a screen reader says about one of them, and what happens when somebody
  /// presses it. Without both, it is only a picture.
  final String Function(int day)? readingOf;
  final ValueChanged<int>? onChosen;

  static const _height = 124.0;

  @override
  Widget build(BuildContext context) {
    final most = max(1, minutes.reduce(max));
    return Semantics(
      container: true,
      label: label,
      explicitChildNodes: onChosen != null,
      excludeSemantics: onChosen == null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Large letters are only as large as the longest name can be.
          final style = context.kit.text(context).small;
          final space = constraints.maxWidth / names.length - 4;
          final widest = [
            for (final name in names)
              widthOfAll(context, [
                TextSpan(text: name),
              ], style.copyWith(fontWeight: FontWeight.w600)),
          ].reduce(max);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (day, minutes) in minutes.indexed)
                Expanded(
                  child: _bar(
                    context,
                    day,
                    minutes / most,
                    style.copyWith(
                      fontSize: style.fontSize! * min(1, space / widest),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _bar(BuildContext context, int day, double share, TextStyle style) {
    final isChosen = day == chosen;
    final ink = DefaultTextStyle.of(context).style.color!;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        SizedBox(
          height: _height,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              widthFactor: 0.72,
              child: StyledContainer(
                startsHidden: false,
                style:
                    (share == 0
                            ? Style(color: ink.withValues(alpha: 0.12))
                            : context.barLook(isChosen: isChosen))
                        .merge(Style(height: max(4, _height * share))),
              ),
            ),
          ),
        ),
        Text(
          names[day],
          maxLines: 1,
          style: isChosen
              ? style.copyWith(color: ink, fontWeight: FontWeight.w600)
              : style,
        ),
      ],
    );
    return switch (onChosen) {
      final onChosen? => MergeSemantics(
        child: Semantics(
          selected: isChosen,
          child: StyledButton.plain(
            semanticLabel: readingOf!(day),
            onPressed: () => onChosen(day),
            style: const Style(
              width: double.infinity,
              minWidth: 0,
              padding: EdgeInsets.symmetric(vertical: 4),
            ),
            child: column,
          ),
        ),
      ),
      null => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: column,
      ),
    };
  }
}

/// What the week was spent on, day by day.
class _EntryDays extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.crew.c, words = c.words, text = context.kit.text(context);
    final week = c.week, entries = c.entriesFor(week);
    if (entries.isEmpty) {
      return context.kit.empty(
        context,
        title: words.noEntries,
        sign: StudioSign.entry,
      );
    }
    final minutes = c.dailyMinutes(week);
    return _Folds(
      child: StyledAccordion(
        multiple: true,
        expanded: c.openDays(week, all: !context.isPhone),
        onExpansionChanged: (days) => c.unfoldDays(week, days.cast<DateTime>()),
        children: [
          for (final day in c.daysWorked(week))
            StyledDisclosure(
              value: day,
              title:
                  '${words.dayHeading(day)}${words.dot}'
                  '${words.duration(minutes[day.weekday - 1])}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, entry)
                      in entries
                          .where((entry) => entry.date == day)
                          .indexed) ...[
                    if (index > 0) const StyledSeparator(),
                    MergeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 12,
                          children: [
                            _ProjectMark(entry.project, size: 28),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 2,
                                children: [
                                  Text(words.text(entry.note), style: text.row),
                                  Facts([
                                    c.projectName(entry.project),
                                    words.timeRange(entry),
                                  ]),
                                ],
                              ),
                            ),
                            Text(
                              words.duration(entry.end - entry.start),
                              style: text.small,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
