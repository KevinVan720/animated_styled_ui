part of '../stint_styled.dart';

extension _Workspaces on BuildContext {
  _WorkspaceState get workspace => host as _WorkspaceState;
}

/// The frame around all pages: how to get to them, how to find something, and
/// what can be started from everywhere.
class _Workspace extends StatefulWidget {
  const _Workspace({super.key, required this.model});

  final StintController model;

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> with StudioHost<_Workspace> {
  @override
  StintController get c => widget.model;

  @override
  StudioKit get kit => const _StyledKit();

  /// The pages stay as they are when the list beside them comes or goes.
  final _shell = GlobalKey();

  /// The projects and the team have the same tabs above them, so their line moves
  /// from one name to the other.
  final projectTabs = GlobalKey();

  /// What the tour shows on the first page.
  final needsSpot = GlobalKey(), timerSpot = GlobalKey();
  final planSpot = GlobalKey(), commandSpot = GlobalKey();

  /// Whether the list of all places, projects and chats is beside every page.
  @override
  bool get beside => MediaQuery.widthOf(context) >= 1024;

  @override
  Widget? get searchAct => beside ? null : _SearchButton();

  @override
  List<Widget> get ownDisplay => [
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: _LookPicker(settings: c.settings),
    ),
    SettingLine(
      w.density,
      kit.pick<bool>(
        context,
        label: w.density,
        value: c.settings.compact,
        options: [(false, w.standard), (true, w.compact)],
        onChanged: (isCompact) =>
            c.settings.update(() => c.settings.compact = isCompact),
      ),
    ),
  ];

  /// Finds everything there is to open or to do.
  void openSearch() {
    if (!maySearch) return;
    showStyledCommandPalette(
      context: context,
      morphs: true,
      semanticLabel: w.searchOrAsk,
      hintText: w.searchOrAsk,
      emptyText: w.noCommands,
      commands: [
        for (final command in commands)
          StyledCommand(
            label: command.label,
            group: command.group,
            keywords: command.keywords,
            icon: ExcludeSemantics(child: command.leading),
            onPressed: command.run,
          ),
        // Try this one: everything on the page moves to the next look.
        for (final look in Look.all)
          StyledCommand(
            label: '${w.look}: ${w.lookName(look)}',
            group: w.appearance,
            icon: const Icon(LucideIcons.paintbrush),
            onPressed: () => c.settings.update(
              () => c.settings.preset = look.name.toLowerCase(),
            ),
          ),
      ],
    );
  }

  /// Everything that can be started, for the button with the plus.
  List<StyledMenuItem> get newItems => [
    for (final (:sign, :short, name: _, :act) in beginnings)
      StyledMenuItem(label: short, icon: kit.sign(sign), onPressed: act),
  ];

  // When somebody chooses another language, all pages are built again, but only
  // the widgets that aren't `const`. So none is that has words.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: crew,
    builder: (context, _) => c.signedIn
        ? StyledTour(
            step: c.tourStep,
            onStepChanged: c.showTourStep,
            steps: [
              for (final (index, (target, side)) in [
                // In a wide window, there is enough space beside it.
                (needsSpot, beside ? RawPopoverSide.end : RawPopoverSide.below),
                (timerSpot, RawPopoverSide.below),
                (planSpot, RawPopoverSide.above),
                (commandSpot, RawPopoverSide.below),
              ].indexed)
                StyledTourStep(
                  target: target,
                  title: w.tourSteps[index].$1,
                  message: w.tourSteps[index].$2,
                  placement: RawPopoverPlacement(
                    side: side,
                    align: RawPopoverAlign.center,
                    gap: 8,
                    margin: 16,
                  ),
                ),
            ],
            child: beside
                ? StyledScaffold(
                    body: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SideList(),
                        Expanded(child: _pages(context)),
                      ],
                    ),
                  )
                : _pages(context),
          )
        : StyledScaffold(
            body: Center(
              child: StyledEmptyState(
                icon: const Icon(LucideIcons.logOutDir),
                title: w.signedOut,
                actions: [
                  StyledButton(
                    onPressed: () => c.signIn(true),
                    child: Text(w.returnToStudio),
                  ),
                ],
              ),
            ),
          ),
  );

  Widget _pages(BuildContext context) {
    final isPhone = context.isPhone;
    final places = [...Place.tabs, if (!isPhone) Place.settings];
    return StyledAppShell(
      key: _shell,
      destinations: [
        for (final place in places)
          StyledDestination(
            icon: kit.sign(signOfPlace(place)),
            badge: waitingIn(place) == 0
                ? null
                : const StyledBadge(tone: StyledTone.accent),
            label: w.nameOf(place),
            // This also says what the dot on it means.
            semanticLabel: waitingIn(place) == 0
                ? null
                : '${w.nameOf(place)}${w.listSeparator}${waitingWords(place)}',
          ),
      ],
      selectedIndex: places.indexOf(isPhone ? c.place.inBar : c.place),
      onDestinationSelected: (index) => go(places[index]),
      showNavigation: isPhone && !opened,
      // The list beside the pages has all of this, and more.
      minWidthForRail: beside ? double.infinity : 600,
      minWidthForDrawer: double.infinity,
      action: beside
          ? null
          : StyledShellAction.menu(
              icon: const Icon(LucideIcons.plus),
              label: w.startNew,
              items: newItems,
            ),
      body: Semantics(
        container: true,
        child: StintPane.body(
          child: switch (c.place) {
            Place.today => _TodayPage(host: this),
            Place.tasks => TasksPlace(host: this),
            Place.projects => roomsPlace(
              this,
              overview: () => _ProjectsPage(host: this),
            ),
            Place.time => _TimePage(host: this),
            Place.settings => SettingsPage(told: told),
            _ => chatsPlace(this),
          },
        ),
      ),
    );
  }
}

/// Opens the search. Only a computer shows the keys for it.
class _SearchButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = context.words.searchOrAsk;
    return _SignButton(
      LucideIcons.search,
      label: label,
      hint: context.isPhone
          ? null
          : '$label${context.words.dot}'
                '${stintShortcut(context, LogicalKeyboardKey.keyK)}',
      onPressed: context.workspace.openSearch,
    );
  }
}

/// A row in the list beside the pages: where it goes, and what is new there.
typedef _Way = ({
  Widget icon,
  String label,

  /// How much is new there, and what a screen reader says about it.
  int count,
  List<String> news,
  bool isHere,
  VoidCallback onPressed,
});

/// The list of all places, projects and chats beside every page of a wide window.
class _SideList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final host = context.workspace, crew = context.crew;
    final c = crew.c, words = c.words, needs = crew.needs.length;

    _Way placeRow(Place place, {int count = 0}) => (
      icon: host.kit.sign(signOfPlace(place)),
      label: words.nameOf(place),
      count: count,
      news: [if (count > 0) words.questionCount(count)],
      isHere: c.place == place,
      onPressed: () => host.go(place),
    );
    _Way projectRow(String id) {
      final unread = crew.roomOf(id).unread;
      return (
        icon: _ProjectMark(id, size: _markSize),
        label: c.projectName(id),
        count: unread,
        news: [if (unread > 0) words.unreadCount(unread)],
        isHere: c.place == Place.projects && c.openedProject == id,
        onPressed: () => host.openRoom(id),
      );
    }

    final sections = <(String?, List<_Way>)>[
      (
        null,
        [
          placeRow(Place.today, count: needs),
          placeRow(Place.tasks),
          placeRow(Place.time),
        ],
      ),
      (
        words.projects,
        [
          for (final project in c.projects) projectRow(project.id),
          (
            icon: host.kit.sign(StudioSign.projects),
            label: words.allProjects,
            count: 0,
            news: const [],
            isHere: c.place == Place.projects && c.openedProject == null,
            onPressed: () => host.go(Place.projects),
          ),
        ],
      ),
      (
        words.nameOf(Place.chats),
        [
          for (final talk in crew.chats) _chatRow(context, talk),
          (
            icon: const Icon(LucideIcons.plus),
            label: words.newChat,
            count: 0,
            news: const [],
            isHere:
                c.place == Place.chats &&
                (c.openedChat == null || c.openedChat == 'new'),
            onPressed: host.newChat,
          ),
        ],
      ),
      (null, [placeRow(Place.settings)]),
    ];
    final ways = [for (final (_, ways) in sections) ...ways];

    return StyledNavigationDrawer(
      semanticLabel: 'Stint',
      style: Style(
        // Larger letters get a wider list, but not all of the window.
        width: 256 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4),
      ),
      header: _SideHeader(),
      footer: _LookButton(settings: c.settings),
      sections: [
        for (final (title, ways) in sections)
          StyledNavigationSection(
            title: title,
            destinations: [
              for (final way in ways)
                StyledDestination(
                  // All names begin at the same place.
                  icon: SizedBox.square(
                    dimension: 24,
                    child: Center(child: way.icon),
                  ),
                  label: way.label,
                  badge: StyledBadge(count: way.count, tone: StyledTone.accent),
                  semanticLabel: [
                    way.label,
                    ...way.news,
                  ].join(words.listSeparator),
                ),
            ],
          ),
      ],
      selectedIndex: max(0, ways.indexWhere((way) => way.isHere)),
      onDestinationSelected: (index) => ways[index].onPressed(),
    );
  }

  /// How large the marks of the projects are, and the faces of the chats.
  static const _markSize = 22.0;

  static _Way _chatRow(BuildContext context, Talk talk) {
    final crew = context.crew, words = context.words;
    final agent = switch (talk.only) {
      final who? => agentOf(who),
      null => null,
    };
    final state = switch (agent) {
      final agent? => switch (crew.stateOf(agent.id)) {
        final state &&
            (RawWorkState.working ||
                RawWorkState.needsYou ||
                RawWorkState.paused) =>
          state,
        _ => null,
      },
      null => null,
    };
    return (
      icon: switch (state) {
        final state? => _AtWork(
          state: state,
          child: TalkFace(talk, size: _markSize),
        ),
        null => TalkFace(talk, size: _markSize),
      },
      label: agent?.name ?? crew.titleOf(talk),
      count: talk.unread,
      news: [
        if (talk.unread > 0) words.unreadCount(talk.unread),
        if (state != null) words.agentState(state),
      ],
      isHere: crew.c.place == Place.chats && crew.c.openedChat == talk.id,
      onPressed: () => context.host.openTalk(talk.id),
    );
  }
}

/// A face with a small sign of what somebody is doing right now.
class _AtWork extends StatelessWidget {
  const _AtWork({required this.state, required this.child});

  final RawWorkState state;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      PositionedDirectional(
        end: -3,
        bottom: -4,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: context.surface,
            shape: const CircleBorder(),
          ),
          child: Padding(
            padding: const EdgeInsets.all(1.5),
            child: context.kit.state(state, size: 12),
          ),
        ),
      ),
    ],
  );
}

/// The name of the app, the button for something new, and the search.
class _SideHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final host = context.workspace, words = context.words;
    final text = context.kit.text(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 12),
          child: Row(
            spacing: 8,
            children: [
              Expanded(child: _Brand(team: words.teamName)),
              StyledMenuButton(
                morphs: true,
                semanticLabel: words.startNew,
                placement: const RawPopoverPlacement(gap: 0),
                items: host.newItems,
                style: const Style(
                  width: 36,
                  height: 36,
                  minWidth: 0,
                  padding: EdgeInsets.zero,
                ),
                child: const Icon(LucideIcons.plus, size: 20),
              ),
            ],
          ),
        ),
        StyledButton.secondary(
          key: host.commandSpot,
          semanticLabel: words.searchOrAsk,
          onPressed: host.openSearch,
          style: const Style(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Row(
            spacing: 8,
            children: [
              const Icon(LucideIcons.search, size: 18),
              Expanded(
                child: Text(
                  words.searchOrAsk,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: const TextStyle(fontWeight: FontWeight.w400),
                ),
              ),
              Text(
                stintShortcut(context, LogicalKeyboardKey.keyK),
                textDirection: TextDirection.ltr,
                style: text.small,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.team});

  final String team;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Stint', style: context.kit.text(context).title),
      Text(
        team,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.kit.text(context).small,
      ),
    ],
  );
}
