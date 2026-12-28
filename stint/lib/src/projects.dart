part of '../stint_styled.dart';

/// A card for each project, or the team.
class _ProjectsPage extends StatelessWidget {
  const _ProjectsPage({required this.host});

  final _WorkspaceState host;

  @override
  Widget build(BuildContext context) {
    final c = host.c, words = host.w;
    return _Page(
      title: words.projects,
      actions: [
        // On a phone, the button beside the bar does this, too.
        if (!context.isPhone)
          StyledButton.secondary(
            icon: const Icon(LucideIcons.plus),
            onPressed: host.newProject,
            child: Text(words.newProject),
          ),
        ?host.searchAct,
      ],
      tabs: _Views(
        key: host.projectTabs,
        StudioViews(
          label: words.projects,
          names: [words.projects, words.team],
          open: c.projectView.index,
          onChanged: (index) => c.showProjects(ProjectView.values[index]),
        ),
      ),
      body: WhenReady(
        host,
        builder: (context) => switch (c.projectView) {
          ProjectView.projects => _ProjectCards(),
          ProjectView.team => TeamList(),
        },
      ),
    );
  }
}

class _ProjectCards extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.crew.c, words = c.words, kit = context.kit;
    final plans = [
      for (final project in c.everyProject) ?c.data.plans[project.id],
    ];
    if (plans.isEmpty) {
      return kit.empty(
        context,
        title: words.nothingHere,
        act: words.newProject,
        sign: StudioSign.project,
        onAct: context.host.newProject,
      );
    }
    final (delivered, open) = (
      [
        for (final plan in plans)
          if (plan.delivered) plan,
      ],
      [
        for (final plan in plans)
          if (!plan.delivered) plan,
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final letters = _lettersIn(context, constraints);
        final columns = letters >= 1000
            ? 3
            : letters >= 620
            ? 2
            : 1;
        return _Stack([
          if (columns == 1)
            kit.list(context, rows: [for (final plan in open) ProjectRow(plan)])
          else
            _Grid(
              columns: columns,
              children: [for (final plan in open) _ProjectCard(plan)],
            ),
          if (delivered.isNotEmpty)
            kit.list(
              context,
              title: words.stageName(ProjectStage.delivered),
              rows: [for (final plan in delivered) ProjectRow(plan)],
            ),
        ]);
      },
    );
  }
}

/// Boxes in columns. All in one row are as high as the highest of them.
class _Grid extends StatelessWidget {
  const _Grid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _Stack(spacing: 16, [
    for (var first = 0; first < children.length; first += columns)
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            for (var index = first; index < first + columns; index++)
              Expanded(
                child:
                    children.elementAtOrNull(index) ?? const SizedBox.shrink(),
              ),
          ],
        ),
      ),
  ]);
}

/// A project: how far it is, its hours, until when, and who works on it.
class _ProjectCard extends StatelessWidget {
  const _ProjectCard(this.plan);

  final ProjectPlan plan;

  @override
  Widget build(BuildContext context) {
    final crew = context.crew, c = crew.c, words = c.words;
    final kit = context.kit, text = kit.text(context), id = plan.project;
    final used = c.minutesOn(id), needs = crew.needsIn(id);
    final isOver = used > plan.budget;
    return StyledCard(
      onPressed: () => context.host.openRoom(id),
      style: const Style(padding: EdgeInsets.all(16)),
      child: Semantics(
        label: [
          c.projectName(id),
          words.stageName(plan.stage),
          words.usedOfBudget(used, plan.budget),
          if (needs > 0) words.waitingForYou(needs),
        ].join(words.listSeparator),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                _ProjectMark(id, size: 40),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(c.projectName(id), style: text.name),
                      Facts([c.clientName(plan.client)]),
                    ],
                  ),
                ),
                if (needs > 0) kit.badge(needs, words.waitingForYou(needs)),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 12,
              children: [
                Expanded(
                  child: Text(words.stageName(plan.stage), style: text.row),
                ),
                Text(words.usedOfBudget(used, plan.budget), style: text.small),
              ],
            ),
            const SizedBox(height: 8),
            StyledProgressBar(
              value: plan.budget == 0
                  ? 0
                  : (used / plan.budget).clamp(0.0, 1.0),
              fillStyle: Style(
                color: isOver ? text.bad : _ProjectMark.signOf(context, id).$2,
              ),
            ),
            const Spacer(),
            const SizedBox(height: 16),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    '${words.due} ${words.shortDate(plan.end)}',
                    style: text.quiet,
                  ),
                ),
                StyledAvatarGroup(
                  avatars: [
                    for (final who in ['maya', ...crew.roomOf(id).members])
                      if (agentOf(who) == null)
                        _avatarOf(context, who, size: 26),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
