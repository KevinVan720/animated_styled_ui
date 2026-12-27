part of '../stint_styled.dart';

/// The third place: the projects of each client, and the team.
extension _Projects on _WorkspaceState {
  Widget projectPlace() => _Places(
    navigator: projectNavigator,
    model: model,
    builder: (context, width) {
      final isWide = width >= _wide;
      if (model.projectView == ProjectView.team) return _team(width);
      return RawListDetail<String>(
        sideBySide: isWide,
        selectedItem: model.openedProject,
        onSelectedItemChanged: (id) {
          if (id == null) model.openProject(null);
        },
        listWidth: 400,
        listBuilder: (_) => StintPane.list(child: _projectList(isTree: isWide)),
        detailRouteBuilder: (builder) => StyledPageRoute(builder: builder),
        detailBuilder: (_, id) => StintPane.detail(
          child: _ProjectPage(
            workspace: this,
            id: id,
            onBack: isWide ? null : () => model.openProject(null),
          ),
        ),
        emptyDetailBuilder: (_) => _NothingOpen(
          maxWidth: _ProjectPage.maxWidth,
          title: words.projects,
          isShown: model.state == DataState.ready,
          icon: LucideIcons.folderOpen,
          text: words.chooseProject,
          hint: words.chooseProjectHelp,
        ),
      );
    },
  );

  Widget _tabs() => StyledTabBar(
    key: projectTabs,
    selectedIndex: model.projectView.index,
    onChanged: (index) => model.showProjects(ProjectView.values[index]),
    tabs: [
      StyledTab(label: words.projects),
      StyledTab(label: words.team),
    ],
  );

  /// A tree beside the project that is open, or a list for each client.
  Widget _projectList({required bool isTree}) => _Page(
    title: words.projects,
    actions: [commandButton],
    child: _Stack(
      children: [
        _tabs(),
        loaded(
          () => isTree
              ? StyledTree<String>(
                  semanticLabel: words.projectsByClient,
                  roots: [
                    for (final client in model.clientsWithWork) client.id,
                  ],
                  initiallyExpanded: {for (final client in clients) client.id},
                  childrenOf: (node) => [
                    for (final plan in model.projectsFor(node)) plan.project,
                  ],
                  labelOf: model.nodeName,
                  iconOf: (node) => Icon(
                    model.projectsFor(node).isEmpty
                        ? LucideIcons.folder
                        : LucideIcons.building2,
                  ),
                  selected: model.openedProject,
                  onActivate: (node) {
                    // A client opens and closes by itself.
                    if (model.projectsFor(node).isEmpty) {
                      model.openProject(node);
                    }
                  },
                )
              : _Stack(
                  children: [
                    for (final client in model.clientsWithWork)
                      StyledListSection(
                        headerText: model.clientName(client.id),
                        children: [
                          for (final plan in model.projectsFor(client.id))
                            _projectRow(plan),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    ),
  );

  Widget _projectRow(ProjectPlan plan) => StyledListTile(
    title: Text(model.projectName(plan.project)),
    subtitle: Text(
      words.metaLine([
        words.stageName(plan.stage),
        words.usedOfBudget(model.minutesOn(plan.project), plan.budget),
      ]),
    ),
    trailing: MediaQuery.textScalerOf(context).scale(1) > 1.3
        ? null
        : _People(model: model, plan: plan, max: 3),
    showArrow: true,
    onPressed: () => model.openProject(plan.project),
  );

  /// The tabs stay where they are above the projects, so that the mouse that
  /// has pressed one is still on it.
  Widget _team(double width) => _Page(
    title: words.projects,
    actions: [commandButton],
    staysAtStart: true,
    child: TabbedPage(
      place: width,
      spacing: 20,
      measure: 1080,
      tabs: _tabs(),
      body: loaded(
        () => StyledListSection(
          children: [
            for (final person in team)
              StyledListTile(
                leading: ExcludeSemantics(
                  child: StyledAvatar(name: words.text(person.name), size: 40),
                ),
                title: Text(words.text(person.name)),
                subtitle: Text(
                  '${words.metaLine([model.roleOf(person.id), words.weekHours(model.weekMinutesOf(person.id))])}\n${_nowOf(model, person.id)}',
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// What somebody works on now.
String _nowOf(StintController model, String person) =>
    switch (model.currentTask(person)) {
      final task? => model.words.nowOn(model.words.text(task.title)),
      null => model.words.noTimerRunning,
    };

/// Who works on a project, with the one who leads it first.
class _People extends StatelessWidget {
  const _People({required this.model, required this.plan, this.max = 4});

  final StintController model;
  final ProjectPlan plan;
  final int max;

  @override
  Widget build(BuildContext context) => Semantics(
    label: model.words.peopleOn(model.peopleOn(plan.project)),
    child: ExcludeSemantics(
      child: StyledAvatarGroup(
        max: max,
        avatars: [
          for (final person in plan.members)
            StyledAvatar(name: model.personName(person)),
        ],
      ),
    ),
  );
}

class _ProjectPage extends StatelessWidget {
  const _ProjectPage({
    required this.workspace,
    required this.id,
    required this.onBack,
  });

  /// How wide what it shows can become.
  static const double maxWidth = 720;

  final _WorkspaceState workspace;
  final String id;
  final VoidCallback? onBack;

  StintController get model => workspace.model;
  StintWords get words => model.words;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: workspace.budget,
    builder: (context, _) {
      final plan = model.data.plans[id];
      if (plan == null) return const SizedBox.shrink();
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) model.openProject(null);
        },
        child: _Page(
          title: model.projectName(id),
          subtitle: model.clientName(plan.client),
          onBack: onBack,
          actions: [if (onBack != null) workspace.commandButton],
          maxWidth: maxWidth,
          child: _Stack(
            spacing: 28,
            children: [
              _stage(plan),
              _budget(context, plan),
              _hours(),
              _members(plan),
              _Section(
                title: words.tasks,
                child: Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(words.openTaskCount(model.openTasksIn(id))),
                    StyledButton.secondary(
                      icon: const Icon(LucideIcons.listChecks),
                      onPressed: () => model.showProjectTasks(id),
                      child: Text(words.showTasks),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _stage(ProjectPlan plan) => _Stack(
    spacing: 14,
    children: [
      StyledStepProgress(
        currentStep: plan.stage.index,
        steps: [
          for (final stage in ProjectStage.values)
            StyledStep(label: words.stageName(stage)),
        ],
      ),
      if (plan.stage.next case final next?)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StyledButton.secondary(
            icon: const Icon(LucideIcons.arrowRightDir),
            onPressed: () => model.advanceStage(id),
            child: Text(words.moveTo(next)),
          ),
        ),
    ],
  );

  Widget _budget(BuildContext context, ProjectPlan plan) {
    final used = model.minutesOn(id);
    final budget = workspace.budget;
    return _Stack(
      spacing: 16,
      children: [
        _Halves(
          isWide: MediaQuery.widthOf(context) >= 600,
          flex: const (2, 3),
          first: StyledTextField(
            controller: budget.showing(id),
            labelText: words.budget,
            suffixText: words.hoursUnit,
            keyboardType: TextInputType.number,
            errorText: budget.error,
            onChanged: budget.changed,
          ),
          second: StyledDateRangePicker(
            labelText: words.dates,
            values: RawDateRange(plan.start, plan.end),
            firstDate: DateTime(2026),
            lastDate: DateTime(2027, 12, 31),
            currentDate: studyToday,
            onChanged: (range) {
              // Until somebody has chosen both days, the old ones stay.
              if (range case RawDateRange(:final start, end: final end?)) {
                model.setDates(id, start, end);
              }
            },
          ),
        ),
        StyledMeter(
          labelText: words.hoursUsed,
          value: used / 60,
          max: plan.budget / 60,
          high: plan.budget / 60 * 0.9,
          optimum: 0,
          valueFormat: RawChartValueFormat.custom(
            (_, _, _) => words.usedOfBudget(used, plan.budget),
          ),
        ),
      ],
    );
  }

  Widget _hours() {
    final chart = model.chartOf(id);
    return _Section(
      title: words.hoursToDate,
      child: StyledAreaChart(
        semanticLabel: words.hoursToDate,
        height: 220,
        labels: chart.labels,
        series: [
          StyledChartSeries(label: words.hoursSeries, values: chart.hours),
          StyledChartSeries(label: words.budget, values: chart.budget),
        ],
        valueFormat: RawChartValueFormat.custom(
          (hours, _, _) => words.wholeHours((hours * 60).round()),
        ),
      ),
    );
  }

  Widget _members(ProjectPlan plan) => _Section(
    title: words.team,
    child: Wrap(
      spacing: 24,
      runSpacing: 12,
      children: [
        for (final (index, person) in plan.members.indexed)
          StyledHoverCard(
            key: ValueKey('person-$person'),
            builder: (context) => _facts(person),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                ExcludeSemantics(
                  child: StyledAvatar(name: model.personName(person), size: 32),
                ),
                Flexible(
                  child: Text(
                    words.metaLine([
                      model.personName(person),
                      if (index == 0) words.lead,
                    ]),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  /// Who somebody is, and what they are doing now.
  Widget _facts(String person) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      Text(
        model.personName(person),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      _Note(model.roleOf(person)),
      Text(_nowOf(model, person)),
      _Note(words.weekHours(model.weekMinutesOf(person))),
    ],
  );
}
