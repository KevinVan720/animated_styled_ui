part of '../stint_styled.dart';

/// The day: what the timer runs on, what waits for an answer, and the plan.
class _TodayPage extends StatelessWidget {
  const _TodayPage({required this.host});

  final _WorkspaceState host;

  @override
  Widget build(BuildContext context) {
    final words = host.w, isPhone = context.isPhone;
    return _Page(
      title: words.today,
      facts:
          '${words.weekday(studyToday)}${words.dot}'
          '${words.shortDate(studyToday)}',
      actions: [
        if (host.searchAct case final search?)
          KeyedSubtree(key: host.commandSpot, child: search),
        // The bar of a phone has no space for it.
        if (isPhone)
          _SignButton(
            LucideIcons.settings2,
            label: words.settings,
            onPressed: () => host.go(Place.settings),
          ),
      ],
      body: WhenReady(
        host,
        builder: (context) => LayoutBuilder(
          builder: (context, constraints) {
            final isWide = _lettersIn(context, constraints) >= 840;
            // On a phone, all questions together are higher than the screen. So
            // the tour shows the first one.
            final needs = isPhone
                ? NeedsYou(spot: host.needsSpot)
                : KeyedSubtree(key: host.needsSpot, child: NeedsYou());
            final plan = KeyedSubtree(key: host.planSpot, child: _Plan());
            return _Stack([
              Semantics(
                header: true,
                child: _Heading(words.greeting, size: isPhone ? 24 : 28),
              ),
              KeyedSubtree(key: host.timerSpot, child: _TimerCard()),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 28,
                  children: [
                    Expanded(flex: 8, child: _Stack([needs, AtWorkNow()])),
                    Expanded(flex: 5, child: plan),
                  ],
                )
              else ...[
                needs,
                plan,
                AtWorkNow(),
              ],
            ]);
          },
        ),
      ),
    );
  }
}

/// What somebody works on right now, and for how long. While the timer stands
/// still, it shows what comes next.
class _TimerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final host = context.host, c = context.crew.c, words = c.words;
    final timer = c.data.timer;
    final (:task, :choices, :next) = host.timer;
    final isRunning = timer != null && task != null;
    final shown = isRunning ? task : next;

    final button = _TimerButton(
      isRunning: isRunning,
      onPressed: isRunning
          ? c.stopTimer
          : next == null
          ? null
          : () => c.track(next.id),
    );
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          shown == null ? words.noTimerTasks : words.text(shown.title),
          style: context.kit.text(context).name.copyWith(fontSize: 16),
        ),
        StreamBuilder(
          stream: c.ticks(const Duration(minutes: 1)),
          initialData: c.repository.now(),
          builder: (context, now) => Facts([
            if (isRunning) ...[
              c.projectName(task.project),
              switch (c.estimateAt(now.data!)) {
                (:final spent, :final estimate) => words.spentOfEstimate(
                  spent,
                  estimate,
                ),
                null => words.since(timer.start),
              },
            ] else
              words.stoppedTimer,
          ]),
        ),
      ],
    );
    final clock = timer == null
        ? _Elapsed(Duration.zero, isRunning: false)
        : StreamBuilder(
            stream: c.ticks(const Duration(seconds: 1)),
            initialData: c.repository.now(),
            builder: (context, now) =>
                _Elapsed(now.data!.difference(timer.start), isRunning: true),
          );
    final change = StyledButton.secondary(
      icon: const Icon(LucideIcons.arrowLeftRight),
      onPressed: choices.isEmpty
          ? null
          : () => _choose(context, isRunning: isRunning),
      child: Text(words.switchTask),
    );

    return StyledCard(
      style: const Style(padding: EdgeInsets.all(16)),
      child: LayoutBuilder(
        builder: (context, constraints) =>
            _lettersIn(context, constraints) >= 640
            ? Row(
                spacing: 16,
                children: [
                  button,
                  Expanded(child: about),
                  clock,
                  change,
                ],
              )
            : _Stack(spacing: 14, [
                Row(
                  spacing: 14,
                  children: [
                    button,
                    Expanded(child: about),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 14,
                  runSpacing: 10,
                  children: [clock, change],
                ),
              ]),
      ),
    );
  }

  static void _choose(BuildContext context, {required bool isRunning}) {
    final host = context.host, c = context.crew.c, words = c.words;
    showStyledCommandPalette(
      context: context,
      morphs: true,
      semanticLabel: words.switchTask,
      hintText: words.search,
      emptyText: words.noMatches,
      commands: [
        for (final task in host.timer.choices)
          StyledCommand(
            label: words.text(task.title),
            group: c.projectName(task.project),
            onPressed: () => isRunning ? c.track(task.id) : host.queue(task.id),
          ),
      ],
    );
  }
}

/// How long the timer has run.
class _Elapsed extends StatelessWidget {
  const _Elapsed(this.time, {required this.isRunning});

  final Duration time;
  final bool isRunning;

  @override
  Widget build(BuildContext context) {
    final words = context.words, reading = words.elapsed(time);
    final style = context.kit.text(context);
    return Semantics(
      identifier: 'stint-elapsed',
      label: words.elapsedLabel(reading),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: StyledContainer(
          startsHidden: false,
          style: Style(
            textStyle: style.title
                .merge(_digits)
                .copyWith(
                  fontSize: 30,
                  height: 1.15,
                  color: isRunning ? null : style.faint,
                ),
          ),
          child: Text(reading, textDirection: TextDirection.ltr),
        ),
      ),
    );
  }
}

/// Starts and stops the timer. While that runs, the button has another shape,
/// which goes tick, tock.
class _TimerButton extends StatelessWidget {
  const _TimerButton({required this.isRunning, required this.onPressed});

  final bool isRunning;
  final VoidCallback? onPressed;

  static const _size = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = context.crew.c, words = c.words;
    final label = isRunning ? words.stopTimer : words.startTimer;
    final (color, ink) = context.accent;
    return StyledTooltip(
      message: label,
      child: Stack(
        alignment: Alignment.center,
        children: [
          StreamBuilder(
            stream: isRunning ? c.ticks(const Duration(seconds: 1)) : null,
            initialData: c.repository.now(),
            builder: (context, now) => _Ticking(
              size: _size,
              isRunning: isRunning,
              isTock: isRunning && now.data!.second.isOdd,
              opacity: onPressed == null ? 0.4 : 1,
            ),
          ),
          StyledButton.plain(
            semanticLabel: label,
            onPressed: onPressed,
            style: Style(
              width: _size,
              height: _size,
              minWidth: 0,
              padding: EdgeInsets.zero,
              color: ink.withValues(alpha: 0),
              side: BorderSide.none,
              shape: const CircleBorder(),
              shadows: const [],
              hovered: Style(color: ink.withValues(alpha: 0.14)),
              pressed: Style(color: ink.withValues(alpha: 0.22)),
            ),
            child: _StartStop(isRunning: isRunning, color: ink, size: 18),
          ),
        ],
      ),
    );
  }
}

/// The shape behind the button of the timer.
class _Ticking extends StatelessWidget {
  const _Ticking({
    required this.size,
    required this.isRunning,
    required this.isTock,
    required this.opacity,
  });

  final double size;
  final bool isRunning;

  /// Whether it has turned to the other side.
  final bool isTock;

  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: StyledContainer(
      startsHidden: false,
      style: context.buttonLook.merge(
        Style(
          width: size,
          height: size,
          margin: EdgeInsets.zero,
          padding: EdgeInsets.zero,
          shape: isRunning ? context.livelyOf(size) : context.tileOf(size),
          // Then there is a petal where there was a gap.
          turns: isTock ? 1 / 16 : 0,
          opacity: opacity,
          motion: const StyleMotion.spring(
            duration: Duration(milliseconds: 380),
            bounce: 0.3,
          ),
        ),
      ),
    ),
  );
}

/// A triangle that turns into a square.
class _StartStop extends StatelessWidget {
  const _StartStop({
    required this.isRunning,
    required this.color,
    required this.size,
  });

  final bool isRunning;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => StyledContainer(
    startsHidden: false,
    style: Style(
      width: size,
      height: size,
      // The middle of a triangle is before that of its box.
      offset: Offset(isRunning ? 0 : size * 0.1, 0),
      scale: isRunning ? 0.9 : 1.05,
      color: color,
      shape: isRunning
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(2)),
            )
          : const TriangleShapeBorder(
              point1: Alignment.topLeft,
              point2: Alignment.centerRight,
              point3: Alignment.bottomLeft,
            ),
    ),
  );
}

/// The tasks of today in an order of one's own.
class _Plan extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.crew.c, words = c.words, tasks = c.todayTasks;
    final done = tasks.where((task) => task.done).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StyledSectionHeader(
          title: words.todaysPlan,
          trailing: tasks.isEmpty
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Text(
                      words.progress(done, tasks.length),
                      style: context.kit.text(context).quiet,
                    ),
                    ExcludeSemantics(
                      child: StyledProgressRing(
                        value: done / tasks.length,
                        style: const Style(width: 18, height: 18),
                      ),
                    ),
                  ],
                ),
        ),
        if (tasks.isEmpty)
          StyledCard(child: Text(words.noTasksToday))
        else
          // The keyboard goes through all of them before it goes on below.
          FocusTraversalGroup(
            child: StyledCard(
              style: const Style(padding: EdgeInsets.symmetric(vertical: 6)),
              child: StyledReorderableList<Task>(
                items: tasks,
                labelOf: (task) => words.text(task.title),
                onReorder: c.movePlan,
                itemBuilder: _row,
              ),
            ),
          ),
      ],
    );
  }

  static Widget _row(BuildContext context, Task task, Widget grip) {
    final c = context.crew.c, words = c.words;
    // The whole row is the checkbox.
    return StyledListTile(
      key: ValueKey('plan-${task.id}'),
      leading: StyledCheckbox(
        key: ValueKey('today-plan-lead-${task.id}'),
        value: task.done,
        onChanged: (isDone) => c.changeTasks([task.id], done: isDone),
      ),
      title: StyledContainer(
        startsHidden: false,
        style: Style(
          textStyle: task.done
              ? TextStyle(
                  color: context.kit.text(context).faint,
                  decoration: TextDecoration.lineThrough,
                )
              : null,
        ),
        child: Text(words.text(task.title)),
      ),
      subtitle: Text(
        [
          c.projectName(task.project),
          if (c.data.timer?.taskId == task.id) words.runningTimer,
        ].join(words.dot),
      ),
      trailing: grip,
    );
  }
}
