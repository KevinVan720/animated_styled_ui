part of '../stint_styled.dart';

/// The fourth place: the hours of a week, and what they say.
extension _Time on _WorkspaceState {
  Widget time() {
    final view = model.timeView;
    return _Page(
      title: words.time,
      actions: [commandButton],
      child: _Stack(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: StyledTabBar(
                selectedIndex: view.index,
                onChanged: (index) => model.showTime(TimeView.values[index]),
                tabs: [
                  for (final view in TimeView.values)
                    StyledTab(label: words.timeView(view)),
                ],
              ),
            ),
          ),
          loaded(
            () => _Stack(
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 8,
                  children: [
                    _weekButtons(),
                    if (view == TimeView.timesheet)
                      StyledButton(
                        icon: const Icon(LucideIcons.plus),
                        onPressed: addTime,
                        child: Text(words.addEntry),
                      ),
                  ],
                ),
                LayoutBuilder(
                  builder: (context, box) {
                    final room = _roomIn(context, box);
                    return switch (view) {
                      TimeView.timesheet => _Halves(
                        isWide: room >= 800,
                        flex: (2, 3),
                        first: _WeekCard(model: model),
                        second: _entries(areAllOpen: room >= 800),
                      ),
                      TimeView.report => _Report(
                        model: model,
                        isWide: room >= 680,
                      ),
                    };
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _weekButtons() => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 4,
    children: [
      StyledIconButton(
        icon: const Icon(LucideIcons.chevronLeftDir),
        semanticLabel: words.previousWeek,
        onPressed: () => model.shiftWeek(-1),
      ),
      _Title(
        '${words.shortDate(model.week)} – '
        '${words.shortDate(addDays(model.week, 6))}',
        size: 17,
      ),
      StyledIconButton(
        icon: const Icon(LucideIcons.chevronRightDir),
        semanticLabel: words.nextWeek,
        onPressed: () => model.shiftWeek(1),
      ),
    ],
  );

  /// What the week was spent on, day by day.
  Widget _entries({required bool areAllOpen}) {
    final week = model.week;
    final entries = model.entriesFor(week);
    final minutes = model.dailyMinutes(week);
    return _Section(
      title: words.entries,
      isInCard: false,
      child: entries.isEmpty
          ? StyledEmptyState(
              icon: const Icon(LucideIcons.timer),
              title: words.noEntries,
            )
          : StyledAccordion(
              multiple: true,
              expanded: model.openDays(week, all: areAllOpen),
              onExpansionChanged: (days) =>
                  model.unfoldDays(week, days.cast<DateTime>()),
              children: [
                for (final day in model.daysWorked(week))
                  StyledDisclosure(
                    value: day,
                    title:
                        '${words.dayHeading(day)}${words.dot}'
                        '${words.duration(minutes[day.weekday - 1])}',
                    child: StyledListSection(
                      children: [
                        for (final entry in entries)
                          if (entry.date == day)
                            StyledListTile(
                              title: Text(words.text(entry.note)),
                              subtitle: Text(
                                '${words.clock(entry.start)}–'
                                '${words.clock(entry.end)}${words.dot}'
                                '${model.projectName(entry.project)}',
                              ),
                              trailing: _Note(
                                words.duration(entry.end - entry.start),
                              ),
                            ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> addTime() async {
    final isSaved = await _openSheet<bool>(
      context,
      title: words.addEntry,
      builder: (_) => _EntryForm(model: model),
    );
    if (isSaved != true || !mounted) return;
    showStyledToast(
      context: context,
      message: words.entrySaved,
      tone: StyledTone.success,
    );
  }
}

/// The hours of the week and its goal, and a bar for each day.
class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.model});

  final StintController model;

  @override
  Widget build(BuildContext context) {
    final words = model.words;
    final total = model.totalMinutes(model.week);
    final target = model.settings.weekTarget;
    final (:hours, :scale) = model.weekProgress;
    return StyledCard(
      child: _Stack(
        children: [
          Wrap(
            spacing: 20,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StyledGauge(
                labelText: words.weekTotal,
                value: hours,
                max: scale,
                size: 148,
                valueFormat: words.hoursFormat,
                semanticValue: words.ofTarget(total, target),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  _Note(words.weekTarget),
                  Text(
                    words.duration(target),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  _Note(words.toTarget(total, target)),
                ],
              ),
            ],
          ),
          StyledBarChart(
            semanticLabel: words.logged,
            height: 160,
            labels: [
              for (var day = 0; day < 7; day++)
                words.weekdayShort(addDays(model.week, day)),
            ],
            series: [
              StyledChartSeries(
                label: words.logged,
                values: [
                  for (final minutes in model.dailyMinutes(model.week))
                    minutes / 60,
                ],
              ),
            ],
            valueFormat: words.hoursFormat,
            emptyText: words.noEntries,
          ),
        ],
      ),
    );
  }
}

/// Some work that somebody forgot to track.
class _EntryForm extends StatefulWidget {
  const _EntryForm({required this.model});

  final StintController model;

  @override
  State<_EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<_EntryForm> {
  late final _entry = EntryDraft(
    widget.model.week == mondayOf(studyToday) ? studyToday : widget.model.week,
  );

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _entry,
    builder: (context, _) {
      final words = widget.model.words;
      final errors = _entry.submitted ? _entry.errors(words) : const {};
      return _Stack(
        spacing: 16,
        children: [
          StyledDateTimePicker(
            labelText: words.starts,
            value: _entry.startsAt,
            firstDate: DateTime(2020),
            lastDate: DateTime(2040, 12, 31),
            currentDate: studyToday,
            errorText: errors['start'],
            onChanged: _entry.setStart,
          ),
          StyledTimePicker(
            labelText: words.ends,
            value: RawTimeOfDay(
              hour: _entry.end ~/ 60,
              minute: _entry.end % 60,
            ),
            errorText: errors['end'],
            onChanged: (time) {
              if (time == null) return;
              _entry.update(() => _entry.end = time.hour * 60 + time.minute);
            },
          ),
          StyledSelect(
            labelText: words.project,
            value: _entry.project,
            options: {
              for (final project in projects)
                project.id: words.text(project.name),
            },
            onChanged: (id) => _entry.update(() => _entry.project = id),
          ),
          StyledTextField(
            labelText: words.note,
            hintText: words.noteHint,
            errorText: errors['note'],
            minLines: 2,
            maxLines: 5,
            onChanged: (text) => _entry.update(() => _entry.note = text),
          ),
          StyledButton(
            onPressed: () {
              if (widget.model.addEntry(_entry)) Navigator.pop(context, true);
            },
            child: Text(words.addEntry),
          ),
        ],
      );
    },
  );
}
