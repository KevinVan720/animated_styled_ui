part of '../stint_styled.dart';

const _placeIcons = {
  Place.today: LucideIcons.calendarDays,
  Place.tasks: LucideIcons.listChecks,
  Place.projects: LucideIcons.folderKanban,
  Place.time: LucideIcons.clock3,
  Place.settings: LucideIcons.settings2,
};

/// The five places of the app, and how to get to them.
class _Workspace extends StatefulWidget {
  const _Workspace({super.key, required this.model});

  final StintController model;

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

/// What all places share. Each of them has a file of its own.
class _WorkspaceState extends State<_Workspace> {
  StintController get model => widget.model;
  StintWords get words => model.words;

  final taskNavigator = GlobalKey<NavigatorState>();
  final projectNavigator = GlobalKey<NavigatorState>();

  /// The tabs above the projects and above the team are the same ones, so that
  /// their line moves from one name to the other.
  final projectTabs = GlobalKey();

  /// The list of tasks, and the open one if it is beside them. Each of them has
  /// its own messages.
  final tasksSide = GlobalKey(), detailSide = GlobalKey();

  final search = TextEditingController();
  late final budget = BudgetText(model);

  /// What the tour shows on the first page.
  final timerSpot = GlobalKey(), planSpot = GlobalKey();
  final weekSpot = GlobalKey(), commandSpot = GlobalKey();

  bool _isAsking = false;

  @override
  void dispose() {
    search.dispose();
    budget.dispose();
    super.dispose();
  }

  /// Asks what to do with a task that isn't saved yet.
  Future<bool> mayLeave() async {
    if (model.draft?.dirty != true) return true;
    if (_isAsking) return false;
    _isAsking = true;
    try {
      final shouldSave = await showStyledAlert<bool>(
        context: context,
        title: words.dirty,
        message: words.leaveMessage,
        actions: [
          StyledAlertAction(label: words.cancel),
          StyledAlertAction(
            label: words.discard,
            value: false,
            isDestructiveAction: true,
          ),
          StyledAlertAction(label: words.save, value: true),
        ],
      );
      if (!mounted || shouldSave == null) return false;
      return !shouldSave || model.saveTask();
    } finally {
      _isAsking = false;
    }
  }

  Future<void> go(Place place) async {
    if (!await mayLeave() || !mounted) return;
    if (model.draft != null) {
      model.openTask(null);
      await WidgetsBinding.instance.endOfFrame;
    }
    if (mounted) model.navigate(place);
  }

  Future<void> open(Task task) async {
    if (model.draft?.task.id == task.id) return;
    if (await mayLeave() && mounted) model.openTask(task);
  }

  void saveWithKeyboard() {
    if (model.signedIn &&
        model.place == Place.tasks &&
        model.draft?.dirty == true &&
        model.saveTask()) {
      releaseSaveFocus();
      showStyledToast(
        context: detailSide.currentContext ?? context,
        message: words.saved,
        tone: StyledTone.success,
      );
    }
  }

  Future<void> takeTour() async {
    await go(Place.today);
    if (mounted && model.place == Place.today) model.startTour();
  }

  void showCommands() {
    if (!model.signedIn || _isAsking || model.tourStep != null) return;
    showStyledCommandPalette(
      context: context,
      semanticLabel: words.commands,
      hintText: words.findCommand,
      emptyText: words.noCommands,
      commands: [
        for (final place in Place.values)
          StyledCommand(
            label: words.place(place),
            icon: Icon(_placeIcons[place]),
            onPressed: () => go(place),
          ),
        StyledCommand(
          label: words.addEntry,
          icon: const Icon(LucideIcons.timer),
          onPressed: addTime,
        ),
        StyledCommand(
          label: words.takeTour,
          icon: const Icon(LucideIcons.circleQuestionMark),
          onPressed: takeTour,
        ),
        // Try this one: everything on the page moves to the next look.
        for (final look in Look.all)
          StyledCommand(
            label: '${words.look}: ${words.lookName(look)}',
            icon: const Icon(LucideIcons.paintbrush),
            onPressed: () => model.settings.update(
              () => model.settings.preset = look.name.toLowerCase(),
            ),
          ),
        if (model.draft != null)
          StyledCommand(
            label: words.save,
            icon: const Icon(LucideIcons.save),
            shortcut: SingleActivator(
              LogicalKeyboardKey.keyS,
              meta: stintCommandKey,
              control: !stintCommandKey,
            ),
            onPressed: saveWithKeyboard,
          ),
      ],
    );
  }

  /// Opens the command palette. A phone has no keyboard for its shortcut, so
  /// only a computer shows that beside the name.
  Widget get commandButton {
    final isNarrow = MediaQuery.widthOf(context) < 600;
    final isOnPhone = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    final button = StyledIconButton(
      icon: Icon(isNarrow ? LucideIcons.search : LucideIcons.command),
      semanticLabel: words.commands,
      showTooltip: isOnPhone,
      onPressed: showCommands,
    );
    if (isOnPhone) return button;
    final shortcut = stintShortcut(context, LogicalKeyboardKey.keyK);
    return StyledTooltip(
      message: '${words.commands}  $shortcut',
      child: button,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      if (!model.signedIn) {
        return StyledScaffold(
          body: Center(
            child: StyledEmptyState(
              icon: const Icon(LucideIcons.logOutDir),
              title: words.signedOut,
              actions: [
                StyledButton(
                  onPressed: () => model.signIn(true),
                  child: Text(words.returnToStudio),
                ),
              ],
            ),
          ),
        );
      }
      final tour = words.tour;
      return StyledTour(
        step: model.tourStep,
        onStepChanged: model.showTourStep,
        steps: [
          for (final (index, target) in [
            timerSpot,
            planSpot,
            weekSpot,
            commandSpot,
          ].indexed)
            StyledTourStep(
              target: target,
              title: tour[index].$1,
              message: tour[index].$2,
            ),
        ],
        child: StyledAppShell(
          destinations: [
            for (final place in Place.values)
              StyledDestination(
                label: words.place(place),
                icon: Icon(_placeIcons[place]),
              ),
          ],
          selectedIndex: model.place.index,
          onDestinationSelected: (index) => go(Place.values[index]),
          showNavigation: model.draft == null && model.openedProject == null,
          header: _Brand(team: words.teamName),
          footer: _LookButton(settings: model.settings),
          body: Semantics(
            container: true,
            child: StintPane.body(
              child: switch (model.place) {
                Place.today => today(),
                Place.tasks => tasks(),
                Place.projects => projectPlace(),
                Place.time => time(),
                Place.settings => settings(),
              },
            ),
          ),
        ),
      );
    },
  );

  /// What the server has sent, or that it hasn't yet, or that it can't.
  Widget loaded(Widget Function() builder) => switch (model.state) {
    DataState.ready => builder(),
    DataState.loading => Semantics(
      label: words.loading,
      liveRegion: true,
      child: const StyledSkeleton(lines: 6),
    ),
    DataState.error => StyledStatusView.error(
      title: words.loadError,
      message: words.retryHelp,
      onRetry: model.refresh,
    ),
  };
}

/// The name of the app, at the top of the navigation at the side.
class _Brand extends StatelessWidget {
  const _Brand({required this.team});

  final String team;

  @override
  Widget build(BuildContext context) => Row(
    // The words are right above those of the places.
    spacing: 8,
    children: [
      const StyledAvatar(
        name: 'Stint',
        size: 32,
        child: Icon(LucideIcons.timer),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Stint',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(team, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    ],
  );
}
