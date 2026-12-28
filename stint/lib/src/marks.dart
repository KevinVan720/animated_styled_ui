part of '../stint_styled.dart';

const _signs = {
  StudioSign.add: LucideIcons.plus,
  StudioSign.back: LucideIcons.arrowLeftDir,
  StudioSign.close: LucideIcons.x,
  StudioSign.check: LucideIcons.check,
  StudioSign.again: LucideIcons.rotateCcw,
  StudioSign.more: LucideIcons.ellipsis,
  StudioSign.edit: LucideIcons.pencil,
  StudioSign.delete: LucideIcons.trash2,
  StudioSign.move: LucideIcons.folderInput,
  StudioSign.complete: LucideIcons.circleCheck,
  StudioSign.selectSeveral: LucideIcons.listChecks,
  StudioSign.picked: LucideIcons.squareCheck,
  StudioSign.notPicked: LucideIcons.square,
  StudioSign.filters: LucideIcons.listFilter,
  StudioSign.play: LucideIcons.play,
  StudioSign.pause: LucideIcons.pause,
  StudioSign.printer: LucideIcons.printer,
  StudioSign.tour: LucideIcons.signpost,
  StudioSign.chat: LucideIcons.messageSquare,
  StudioSign.project: LucideIcons.folderPlus,
  StudioSign.task: LucideIcons.listPlus,
  StudioSign.entry: LucideIcons.timer,
  StudioSign.write: LucideIcons.squarePen,
  StudioSign.talks: LucideIcons.messagesSquare,
  StudioSign.folder: LucideIcons.folder,
  StudioSign.text: LucideIcons.fileText,
  StudioSign.map: LucideIcons.map,
  StudioSign.picture: LucideIcons.image,
  StudioSign.sheet: LucideIcons.fileSpreadsheet,
  StudioSign.today: LucideIcons.calendarDays,
  StudioSign.tasks: LucideIcons.listChecks,
  StudioSign.projects: LucideIcons.folderKanban,
  StudioSign.time: LucideIcons.clock3,
  StudioSign.chats: LucideIcons.messageSquare,
  StudioSign.settings: LucideIcons.settings2,
  StudioSign.open: LucideIcons.circleDashed,
  StudioSign.light: LucideIcons.sun,
  StudioSign.dark: LucideIcons.moon,
};

const _agentSigns = {
  'quill': LucideIcons.feather,
  'tally': LucideIcons.tally5,
  'pin': LucideIcons.pin,
};

const _projectSigns = [
  LucideIcons.panelsTopLeft,
  LucideIcons.bookOpen,
  LucideIcons.shapes,
  LucideIcons.signpost,
  LucideIcons.printer,
];

/// The signs that a new project can have.
const _newProjectSigns = [
  LucideIcons.leaf,
  LucideIcons.map,
  LucideIcons.camera,
  LucideIcons.palette,
  LucideIcons.bird,
  LucideIcons.trees,
  LucideIcons.megaphone,
  LucideIcons.store,
];

/// A color for each person and each project. Everybody can tell each one from the
/// next, also somebody who can't tell red from green.
const _inksOnLight = [
  Color(0xFF257DE0),
  Color(0xFFF47230),
  Color(0xFF00B894),
  Color(0xFFF2A600),
  Color(0xFFEE7FAC),
  Color(0xFF008A17),
  Color(0xFF6A4CE2),
  Color(0xFFEC4647),
];

const _inksOnDark = [
  Color(0xFF338CED),
  Color(0xFFE76624),
  Color(0xFF00A888),
  Color(0xFFD28E05),
  Color(0xFFE24D8B),
  Color(0xFF0AAC23),
  Color(0xFF9887EF),
  Color(0xFFEB6263),
];

/// The color [ink], but dark or light enough to be read on a box of the color
/// [on].
Color _readable(Color ink, {required Color on, double contrast = 4.5}) {
  double contrastOf(Color color) {
    final (a, b) = (color.computeLuminance(), on.computeLuminance());
    return (max(a, b) + 0.05) / (min(a, b) + 0.05);
  }

  final end = on.computeLuminance() > 0.18
      ? const Color(0xFF000000)
      : const Color(0xFFFFFFFF);
  for (var part = 0.0; part < 1; part += 0.05) {
    final color = Color.lerp(ink, end, part)!;
    if (contrastOf(color) >= contrast) return color;
  }
  return end;
}

/// What a look says about colors and shapes that belong to no component.
extension _Look on BuildContext {
  /// The settings. The theme changes with them, so who asks for them is built
  /// again.
  StintSettings get _settings {
    StyledTheme.of(this);
    return crew.c.settings;
  }

  /// The look of the app right now.
  Look get look => _lookOf(_settings);

  bool get isDark => switch (_settings.appearance) {
    Appearance.system =>
      MediaQuery.platformBrightnessOf(this) == Brightness.dark,
    final appearance => appearance == Appearance.dark,
  };

  /// The color of all boxes.
  Color get surface =>
      StyledTheme.of(this).surfaceColor ??
      (isDark ? const Color(0xFF1E1E22) : const Color(0xFFFFFFFF));

  /// The color of a person or a project, by its number.
  Color inkAt(int number) {
    final inks = isDark ? _inksOnDark : _inksOnLight;
    return inks[max(0, number) % inks.length];
  }

  Color inkOf(String who) => inkAt(everybody.indexOf(who));

  /// A little of the color [ink] for a box, and what can be read on that.
  (Color, Color) tintOf(Color ink) {
    final ground = Color.alphaBlend(
      ink.withValues(alpha: isDark ? 0.24 : 0.16),
      surface,
    );
    return (ground, _readable(ink, on: ground));
  }

  /// The color of the most important buttons, and what can be read on that.
  (Color, Color) get accent {
    final theme = StyledTheme.of(this);
    final color = theme.button?.color ?? theme.accentColor ?? inkAt(0);
    return (
      color,
      theme.button?.textStyle?.color ??
          (color.computeLuminance() > 0.4
              ? const Color(0xFF000000)
              : const Color(0xFFFFFFFF)),
    );
  }

  /// What those buttons are made of, for something else that belongs to them.
  Style get buttonLook {
    final theme = StyledTheme.of(this);
    final (color, ink) = accent;
    return Style(
      color: color,
      textStyle: TextStyle(color: ink),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(theme.cornerRadius ?? 10),
      ),
    ).merge(theme.button);
  }

  /// The shape of a small tile of this [size]. It has the corners of the look, so
  /// that nobody takes it for a round picture of a person.
  OutlinedBorder tileOf(double size) => switch (look.name) {
    'Bloom' => Petals(depth: size * 0.09, count: 8),
    'Cut' => BeveledRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.2),
    ),
    'Print' => const RoundedRectangleBorder(),
    'Sketch' => RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
    _ => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
  };

  /// What a tile turns into while something goes on. A small turn moves each of
  /// its corners or petals to where there was a gap.
  OutlinedBorder livelyOf(double size) => switch (look.name) {
    'Cut' || 'Print' => const PolygonShapeBorder(sides: 8),
    _ => Petals(depth: size * 0.09, count: 8),
  };

  /// What a bar in a chart looks like. The one that is chosen has the color of the
  /// app, and all others only a little of it.
  Style barLook({required bool isChosen}) {
    final name = look.name;
    final color = accent.$1.withValues(alpha: 1);
    // By hand, a box has lines instead of a color, and those are strong soon.
    final part = name == 'Sketch' ? 0.07 : 0.3;
    return Style(
      color: isChosen ? color : color.withValues(alpha: part),
      shape: switch (name) {
        'Bloom' when isChosen => const Petals(depth: 3, length: 12, radius: 10),
        'Sketch' => RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(2),
        ),
        _ => RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
      },
    ).merge(StyledTheme.of(this).chartMark);
  }
}

/// A sign on a tile.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.size,
    required this.color,
    required this.ink,
    required this.child,
  });

  final double size;

  /// The color of the tile, and that of the sign on it.
  final Color color, ink;

  final Widget child;

  @override
  Widget build(BuildContext context) => StyledContainer(
    startsHidden: false,
    style: Style(
      width: size,
      height: size,
      childAlignment: Alignment.center,
      color: color,
      shape: context.tileOf(size),
      textStyle: TextStyle(color: ink),
    ),
    child: IconTheme.merge(
      data: IconThemeData(size: size * 0.54, applyTextScaling: false),
      child: child,
    ),
  );
}

/// Two letters of a person's name, in their color.
StyledAvatar _avatarOf(
  BuildContext context,
  String who, {
  required double size,
}) {
  final (ground, ink) = context.tintOf(context.inkOf(who));
  return StyledAvatar(
    name: context.words.avatarName(context.crew.c.personName(who)),
    size: size,
    style: Style(
      color: ground,
      textStyle: TextStyle(color: ink),
    ),
  );
}

/// The picture of somebody: a person has letters in the shape that the look gives
/// an avatar, and an agent has a sign on a strong tile.
class _Face extends StatelessWidget {
  const _Face(this.who, {this.size = 36});

  final String who;
  final double size;

  @override
  Widget build(BuildContext context) {
    final name = context.crew.c.personName(who), ink = context.inkOf(who);
    return Semantics(
      image: true,
      label: name,
      child: ExcludeSemantics(
        child: switch (_agentSigns[who]) {
          null => _avatarOf(context, who, size: size),
          final sign => _Tile(
            size: size,
            color: _readable(ink, on: const Color(0xFFFFFFFF), contrast: 3.2),
            ink: const Color(0xFFFFFFFF),
            child: Icon(sign),
          ),
        },
      ),
    );
  }
}

/// The sign of a project in its color.
class _ProjectMark extends StatelessWidget {
  const _ProjectMark(this.project, {this.size = 36});

  final String project;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (sign, ink) = signOf(context, project);
    final (ground, onGround) = context.tintOf(ink);
    return _Tile(size: size, color: ground, ink: onGround, child: Icon(sign));
  }

  static (IconData, Color) signOf(BuildContext context, String project) {
    if (context.crew.signOf(project) case (:final sign, :final hue)?) {
      return (_newProjectSigns[sign], context.inkAt(hue));
    }
    final index = projects.indexWhere((other) => other.id == project);
    return (_projectSigns[max(0, index)], context.inkAt(index));
  }
}
