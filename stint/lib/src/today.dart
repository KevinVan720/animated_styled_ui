part of '../stint_styled.dart';

/// The first place: what to do today, and what the others are doing.
extension _Today on _WorkspaceState {
  Widget today() => _Page(
    title: words.today,
    subtitle: words.teamName,
    actions: [
      StyledIconButton(
        icon: const Icon(LucideIcons.circleQuestionMark),
        semanticLabel: words.takeTour,
        onPressed: takeTour,
      ),
      // Only here, because two pages can be there while one goes away.
      KeyedSubtree(key: commandSpot, child: commandButton),
    ],
    child: loaded(
      () => LayoutBuilder(
        builder: (context, box) {
          final room = _roomIn(context, box);
          final isWide = room >= 610;
          final summary = KeyedSubtree(
            key: weekSpot,
            child: _WeekSummary(
              model: model,
              isNarrow: room < 230,
              fillsHeight: isWide,
              onTasksPressed: () => go(Place.tasks),
              onHoursPressed: () => go(Place.time),
            ),
          );
          return _Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  _Note(
                    '${words.weekday(studyToday)}${words.dot}'
                    '${words.shortDate(studyToday)}',
                  ),
                  Semantics(
                    header: true,
                    child: _Title(words.greeting, size: 28),
                  ),
                ],
              ),
              KeyedSubtree(
                key: timerSpot,
                child: _TimerCard(model: model, isWide: isWide),
              ),
              if (isWide) ...[
                // Both are as high as the higher one, so that the titles below
                // them share a line.
                IntrinsicHeight(
                  child: _Halves(
                    isWide: true,
                    flex: _columns,
                    alignment: CrossAxisAlignment.stretch,
                    first: _plan(),
                    second: summary,
                  ),
                ),
                _Halves(
                  isWide: true,
                  flex: _columns,
                  first: _Stack(children: [_blocks(), _later()]),
                  second: _Stack(children: [_people(), _feed()]),
                ),
              ] else ...[
                summary,
                _plan(),
                _blocks(),
                _people(),
                _feed(),
                _later(),
              ],
            ],
          );
        },
      ),
    ),
  );

  /// Today's tasks in an order of one's own: each row has a grip.
  Widget _plan() {
    final tasks = model.todayTasks;
    return KeyedSubtree(
      key: planSpot,
      child: _Section(
        key: const ValueKey('today-plan-face'),
        title: words.todaysPlan,
        note: tasks.isEmpty
            ? null
            : words.progress(
                tasks.where((task) => task.done).length,
                tasks.length,
              ),
        isInCard: tasks.isEmpty,
        child: tasks.isEmpty
            ? Text(words.noTasksToday)
            : FocusTraversalGroup(
                key: const ValueKey('today-plan'),
                child: StyledCard(
                  style: const Style(
                    padding: EdgeInsets.symmetric(vertical: 6),
                  ),
                  child: StyledReorderableList<Task>(
                    items: tasks,
                    labelOf: (task) => words.text(task.title),
                    onReorder: model.movePlan,
                    itemBuilder: _planRow,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _planRow(BuildContext context, Task task, Widget grip) {
    final isRunning = model.data.timer?.taskId == task.id;
    // The whole row is the checkbox.
    return StyledListTile(
      key: ValueKey('plan-${task.id}'),
      leading: StyledCheckbox(
        key: ValueKey('today-plan-lead-${task.id}'),
        value: task.done,
        onChanged: (isDone) => model.changeTasks([task.id], done: isDone),
      ),
      title: Text(
        words.text(task.title),
        style: task.done
            ? TextStyle(
                color: _faintIn(context),
                decoration: TextDecoration.lineThrough,
              )
            : null,
      ),
      subtitle: Text(
        words.metaLine([
          model.projectName(task.project),
          if (isRunning) words.runningTimer,
        ]),
      ),
      trailing: grip,
    );
  }

  Widget _blocks() {
    final blocks = model.todayBlocks;
    return _Section(
      title: words.timeBlocks,
      isInCard: blocks.isEmpty,
      child: blocks.isEmpty
          ? Text(words.noBlocks)
          : StyledListSection(
              children: [
                for (final (index, block) in blocks.indexed)
                  StyledListTile(
                    leading: Icon(
                      LucideIcons.clock3,
                      size: 18,
                      key: ValueKey('today-blocks-lead-$index'),
                    ),
                    title: Text(words.text(block.note)),
                    subtitle: Text(
                      words.metaLine([
                        words.timeRange(block),
                        model.projectName(block.project),
                      ]),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _later() {
    final tasks = model.laterThisWeek;
    return _Section(
      title: words.laterThisWeek,
      action: StyledButton.plain(
        onPressed: () => go(Place.tasks),
        child: Text(words.viewTasks),
      ),
      isInCard: tasks.isEmpty,
      child: tasks.isEmpty
          ? Text(words.allClear)
          : StyledListSection(
              children: [
                for (final task in tasks)
                  StyledListTile(
                    leading: Icon(
                      LucideIcons.calendarDays,
                      size: 18,
                      key: ValueKey('today-later-lead-${task.id}'),
                    ),
                    title: Text(words.text(task.title)),
                    subtitle: Text(
                      words.metaLine([
                        model.projectName(task.project),
                        words.weekday(task.due),
                      ]),
                    ),
                    onPressed: () => open(task),
                  ),
              ],
            ),
    );
  }

  Widget _people() => _Section(
    title: words.teamActivity,
    isInCard: false,
    child: StyledListSection(
      children: [
        for (final person in team)
          StyledListTile(
            leading: ExcludeSemantics(
              child: StyledAvatar(
                key: ValueKey('today-team-lead-${person.id}'),
                name: words.text(person.name),
                size: 34,
              ),
            ),
            title: Text(words.text(person.name)),
            subtitle: Text(switch (model.currentTask(person.id)) {
              final task? => words.text(task.title),
              null => words.notTracking,
            }),
          ),
      ],
    ),
  );

  /// What the team has just done. Only the times change from minute to minute.
  Widget _feed() => _Section(
    title: words.recentActivity,
    child: StreamBuilder(
      stream: model.ticks(const Duration(minutes: 1)),
      initialData: model.repository.now(),
      builder: (context, now) => model.data.activity.isEmpty
          ? Text(words.noActivity)
          : StyledTimeline(
              key: const ValueKey('today-feed'),
              entries: [
                for (final event in model.data.activity)
                  StyledTimelineEntry(
                    title: Text(
                      words.eventAction(event, model.personName(event.person)),
                    ),
                    child: Text(words.text(event.subject)),
                    timeText: words.timeAgo(event.at, now.data!),
                  ),
              ],
            ),
    ),
  );
}

/// How wide both columns are: the timer above them has the same.
const _columns = (6, 5);

/// The task that somebody works on now, and for how long.
class _TimerCard extends StatelessWidget {
  const _TimerCard({required this.model, required this.isWide});

  final StintController model;

  /// Whether the page has two columns. The time starts where the second does.
  final bool isWide;

  StintWords get _words => model.words;

  Task? get _task =>
      model.data.timer == null ? null : model.currentTask('maya');

  List<Task> get _others => [
    for (final task in model.openTasks)
      if (task.id != model.data.timer?.taskId) task,
  ];

  void _choose(BuildContext context) => showStyledCommandPalette(
    context: context,
    semanticLabel: _task == null ? _words.startTimer : _words.switchTask,
    hintText: _words.search,
    emptyText: _words.noMatches,
    commands: [
      for (final task in _others)
        StyledCommand(
          label: _words.text(task.title),
          detail: model.projectName(task.project),
          onPressed: () => model.track(task.id),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return StyledCard(
      key: const ValueKey('today-timer-card'),
      child: LayoutBuilder(
        builder: (context, box) {
          final room = _roomIn(context, box);
          final time = _clock(isSmall: room >= 560 && room < 940);
          if (isWide && room >= 860) {
            return _Halves(
              isWide: true,
              flex: _columns,
              alignment: CrossAxisAlignment.center,
              first: _title(context),
              second: _besideTitle(context, time, isAtEnd: false),
            );
          }
          if (room >= 560) {
            return Row(
              spacing: 20,
              children: [
                Expanded(child: _title(context)),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.7),
                  child: _besideTitle(context, time, isAtEnd: true),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [_title(context), time, _buttons(context)],
          );
        },
      ),
    );
  }

  /// The [time] and the buttons in one line. In Spanish, the buttons are below
  /// the time, because their words are long.
  ///
  /// This doesn't look at how wide the buttons are. Otherwise, they would jump
  /// into another line while somebody goes to a look with wider ones. If those
  /// need a bit more space, the digits get a bit smaller.
  Widget _besideTitle(
    BuildContext context,
    Widget time, {
    required bool isAtEnd,
  }) {
    final isBelow = _words.switchTask.length > 12;
    return Flex(
      direction: isBelow ? Axis.vertical : Axis.horizontal,
      mainAxisSize: isBelow || isAtEnd ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: !isBelow
          ? CrossAxisAlignment.center
          : isAtEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      spacing: isBelow ? 8 : 14,
      children: [
        Flexible(child: time),
        _buttons(context),
      ],
    );
  }

  Widget _title(BuildContext context) {
    final task = _task;
    final isRunning = task != null;
    return Column(
      key: const ValueKey('today-timer-title'),
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        StyledTag(
          label: isRunning ? _words.runningTimer : _words.stoppedTimer,
          icon: Icon(isRunning ? LucideIcons.timer : LucideIcons.timerOff),
          tone: isRunning ? StyledTone.success : StyledTone.neutral,
        ),
        const SizedBox(height: 2),
        _Title(
          isRunning ? _words.text(task.title) : _words.chooseTask,
          size: 20,
        ),
        if (isRunning) ...[
          _Note(model.projectName(task.project)),
          StreamBuilder(
            stream: model.ticks(const Duration(minutes: 1)),
            initialData: model.repository.now(),
            builder: (context, now) => switch (model.estimateAt(now.data!)) {
              final time? => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: _Stack(
                  spacing: 6,
                  children: [
                    StyledProgressBar(
                      value: time.spent / time.estimate,
                      semanticLabel: _words.againstEstimate,
                    ),
                    _Note(
                      _words.spentOfEstimate(time.spent, time.estimate),
                      size: 12,
                    ),
                  ],
                ),
              ),
              null => const SizedBox.shrink(),
            },
          ),
        ] else if (_others.isEmpty)
          Text(_words.noTimerTasks),
      ],
    );
  }

  /// The time that the timer shows. Between a title and two buttons, there is
  /// only space for small digits.
  Widget _clock({required bool isSmall}) => switch (model.data.timer) {
    null => Builder(builder: (context) => _time(context, null, isSmall)),
    _ => StreamBuilder(
      stream: model.ticks(const Duration(seconds: 1)),
      initialData: model.repository.now(),
      builder: (context, now) => _time(context, now.data, isSmall),
    ),
  };

  Widget _time(BuildContext context, DateTime? now, bool isSmall) {
    final timer = model.data.timer;
    final reading = _words.elapsed(
      now == null || timer == null
          ? Duration.zero
          : now.difference(timer.start),
    );
    final digits = Column(
      key: const ValueKey('today-timer-digits'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          identifier: 'stint-elapsed',
          label: _words.elapsedLabel(reading),
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              reading,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: isSmall ? 30 : 38,
                height: 1.15,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: timer == null ? _faintIn(context) : null,
              ),
            ),
          ),
        ),
        if (timer != null) _Note(_words.since(timer.start), size: 12),
      ],
    );
    // There is more space above the digits than below the note, so without this
    // they would look too low beside the buttons.
    return Padding(
      padding: EdgeInsets.only(bottom: isSmall ? 4.5 : 6),
      child: digits,
    );
  }

  Widget _buttons(BuildContext context) {
    final onChoose = _others.isEmpty ? null : () => _choose(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        StyledButton(
          key: const ValueKey('today-action-first'),
          icon: Icon(_task == null ? LucideIcons.play : LucideIcons.square),
          onPressed: _task == null ? onChoose : model.stopTimer,
          child: Text(_task == null ? _words.startTimer : _words.stopTimer),
        ),
        if (_task != null)
          StyledButton.secondary(
            key: const ValueKey('today-action-last'),
            icon: const Icon(LucideIcons.arrowLeftRight),
            onPressed: onChoose,
            child: Text(_words.switchTask),
          ),
      ],
    );
  }
}
