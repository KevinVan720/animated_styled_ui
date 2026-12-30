# A look of its own

The look of an app is one `StyledThemeData`, and a second one with only what is different in the dark. No page has to
change for it. If the theme changes while the app runs, everything moves to its new look.

## From the whole to the parts

Write it in this order, and stop as soon as it looks right. A quiet look needs ten lines.

1. **Values** for everything: `accentColor`, `pageColor`, `surfaceColor`, `textStyle`, `cornerRadius`, `density`,
   `motion`.
2. **Kinds**, each a `Style` for many components:
   - `fields`: what somebody types or chooses in
   - `boxes`: what is around the content of a page, such as cards, lists, tables, numbers and a calendar
   - `popups`: what floats in front of a page, such as menus, popovers and dialogs. A sheet at the edge of the screen
     isn't one of them, but in the middle of a wide window it is a dialog.
   - `titles`: all titles, for example with a font of their own
3. **Parts**: one `Style` for one part of one component, such as `button`, `switchThumb` or `tabIndicator`. The name is
   that of the component, and then that of the part. All of them are in [theme.md](theme.md).

Each of these goes on top of the one before, and only needs what is different. The rest fits by itself:

- Texts and marks can be read on every color that you give a component.
- In a card with the accent color, what is filled or switched on has the color of the texts there. So a button in it
  needs no `style`.
- Everything gets a little darker or lighter under a mouse, on any color. What is chosen, wrong, disabled or has the
  focus looks like that, too.
- Smaller parts get less of the `cornerRadius`, and dialogs a little more. What is round, such as a `StyledAvatar`, a
  `StyledSwitch` or a `StyledBadge`, stays like that, unless you give it another `shape`.

What a `Style` can have is in [style.md](style.md): colors, gradients, borders, shadows, shapes, sizes, texts, motion,
and other styles for the states.

## Three looks to start from

**Quiet**, for tools and for everything with a lot of content:

```dart
/// Thin lines and small corners. Only what floats has a shadow.
const quiet = StyledThemeData(
  accentColor: Color(0xFF3B4CCA),
  pageColor: Color(0xFFFAFAF8),
  surfaceColor: Color(0xFFFFFFFF),
  textStyle: TextStyle(color: Color(0xFF1D1D1B), fontSize: 15, height: 1.35),
  cornerRadius: 7,
  boxes: Style(
    side: BorderSide(color: Color(0xFFE6E6E1)),
    shadows: [],
  ),
  titles: Style(textStyle: TextStyle(fontWeight: FontWeight.w600)),
  secondaryButton: Style(
    color: Color(0xFFFFFFFF),
    side: BorderSide(color: Color(0xFFD5D5CF)),
  ),
);

const quietDark = StyledThemeData(
  accentColor: Color(0xFFA9B4FF),
  pageColor: Color(0xFF151514),
  surfaceColor: Color(0xFF1E1E1C),
  textStyle: TextStyle(color: Color(0xFFEDEDEA)),
  boxes: Style(side: BorderSide(color: Color(0xFF33332F))),
  popups: Style(
    color: Color(0xFF292926),
    side: BorderSide(color: Color(0xFF45453F)),
  ),
  secondaryButton: Style(
    color: Color(0xFF1E1E1C),
    side: BorderSide(color: Color(0xFF45453F)),
  ),
);
```

**Soft**, for something friendly:

```dart
/// Round, with colorful shadows instead of lines.
const soft = StyledThemeData(
  accentColor: Color(0xFF7C3AED),
  pageColor: Color(0xFFFAF8FF),
  surfaceColor: Color(0xFFFFFFFF),
  textStyle: TextStyle(color: Color(0xFF241B3A), fontSize: 15, height: 1.35),
  cornerRadius: 14,
  motion: StyleMotion.spring(
    duration: Duration(milliseconds: 320),
    bounce: 0.2,
  ),
  boxes: Style(side: BorderSide.none, shadows: glow),
  popups: Style(side: BorderSide.none, shadows: glow),
  button: Style(
    gradient: violet,
    shape: StadiumBorder(),
    textStyle: TextStyle(color: Color(0xFFFFFFFF)),
    hovered: Style(offset: Offset(0, -1), shadows: glow),
  ),
  secondaryButton: Style(
    color: Color(0xFFEFE8FF),
    textStyle: TextStyle(color: Color(0xFF6326C9)),
  ),
  floatingButton: Style(
    gradient: violet,
    shadows: glow,
    textStyle: TextStyle(color: Color(0xFFFFFFFF)),
  ),
  segmentedButton: Style(color: Color(0xFFEFE8FF), shape: StadiumBorder()),
  segment: Style(shape: StadiumBorder()),
  segmentIndicator: Style(shape: StadiumBorder()),
  chip: Style(shape: StadiumBorder()),
);

const softDark = StyledThemeData(
  accentColor: Color(0xFFC4A8FF),
  pageColor: Color(0xFF14101F),
  surfaceColor: Color(0xFF211A33),
  textStyle: TextStyle(color: Color(0xFFF1EBFF)),
  popups: Style(color: Color(0xFF2E2547)),
  secondaryButton: Style(
    color: Color(0xFF33284F),
    textStyle: TextStyle(color: Color(0xFFD9C8FF)),
  ),
  segmentedButton: Style(color: Color(0xFF33284F)),
);

const violet = LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFFC026A8)]);
const glow = [
  BoxShadow(color: Color(0x1F7C3AED), blurRadius: 18, offset: Offset(0, 6)),
];
```

**Printed**, for something loud. A look with strong lines needs more parts than others: as soon as one thing has a line,
everything beside it needs one, too. The colors depend on `isDark`, so one function makes both themes, with
`theme: printed(), darkTheme: printed(isDark: true)`:

```dart
/// Strong lines and hard shadows, like a poster.
StyledThemeData printed({bool isDark = false}) {
  const black = Color(0xFF141414), yellow = Color(0xFFFFD43B);
  final ink = isDark ? const Color(0xFFF5F2EC) : black;
  final paper = isDark ? const Color(0xFF2C2723) : const Color(0xFFFFFFFF);
  final line = BorderSide(color: ink, width: 2);
  final drop = [BoxShadow(color: ink, offset: const Offset(3, 3))];
  // A button is pushed down onto its own shadow.
  const pressed = Style(offset: Offset(3, 3), scale: 1, shadows: []);
  final box = Style(color: paper, side: line, shadows: drop);
  const square = RoundedRectangleBorder();
  return StyledThemeData(
    accentColor: yellow,
    pageColor: isDark ? const Color(0xFF1B1815) : const Color(0xFFFFF7EA),
    surfaceColor: paper,
    textStyle: TextStyle(color: ink, fontSize: 15, height: 1.35),
    chartColors: [ink, const Color(0xFFE8590C), const Color(0xFF4C7DF0)],
    cornerRadius: 0,
    motion: const StyleMotion.spring(duration: Duration(milliseconds: 160)),
    fields: Style(color: paper, side: line),
    boxes: box,
    popups: box,
    titles: const Style(textStyle: TextStyle(fontWeight: FontWeight.w900)),
    button: Style(side: line, shadows: drop, pressed: pressed),
    secondaryButton: box.merge(const Style(pressed: pressed)),
    destructiveButton: Style(side: line, shadows: drop, pressed: pressed),
    floatingButton: Style(side: line, shadows: drop, pressed: pressed),
    checkbox: Style(side: line),
    chip: Style(shape: square, side: line),
    switchTrack: Style(shape: square, side: line),
    switchThumb: const Style(
      width: 14,
      height: 14,
      margin: EdgeInsets.all(3),
      color: black,
      shape: square,
    ),
    segmentedButton: Style(color: paper, side: line),
    segmentIndicator: const Style(color: yellow, shadows: []),
    slider: Style(height: 8, color: paper, shape: square, side: line),
    sliderFill: Style(shape: square, side: line),
    sliderThumb: Style(width: 14, height: 24, shape: square, side: line),
    progressBar: Style(height: 12, color: paper, shape: square, side: line),
    progressFill: Style(shape: square, side: line),
    tabIndicator: Style(height: 4, color: ink),
    tag: Style(shape: square, side: line),
    banner: Style(side: line),
    toast: Style(side: line, shadows: drop),
    separator: Style(height: 2, color: ink),
  );
}
```

## In the dark

The `darkTheme` goes on top of the `theme`. Every color that is there needs another one for the dark, and nothing else.

- The page is nearly black, and what is in front of it a little lighter. Shadows can hardly be seen there, so what
  floats is lighter once more: the `popups` have another color than the `boxes`.
- The accent color is lighter and less strong. The same one as on a white page is too dark for texts.
- The texts are nearly white. Their color also tells the components that the page is dark.

## Shapes

- **All corners belong to one family.** Either the `cornerRadius` is enough, or the same kind of shape goes into
  `fields`, `boxes`, `popups` and `button`, and into the small parts beside them. Every shape of Flutter and all those
  in [shapes.md](shapes.md) fit. For corners that are cut off, for example:
  `RectangleShapeBorder(borderRadius: …, cornerStyles: RectangleCornerStyles.all(CornerStyle.straight))`.
- **Small is enough.** 6 to 14 pixels for boxes, and less for what is in them. A box in a box has the radius of the
  outer one, minus the distance between them.
- **A state is the same shape, only more so.** What is chosen can have rounder corners, or some that are cut off a
  little deeper. It doesn't turn from a rectangle into a trapezoid.
- **One shape can stand out**, such as a star for a favorite, or the cover of a song. More than one of them is too much
  for a page.

If none of them is right, draw your own from a few points. It can turn into every other one, too:

```dart
/// A leaf. Its points are in a box of 24 by 24, and are stretched to the size of
/// the real one.
final leaf = PathShapeBorder(
  path: DynamicPath(
    size: const Size(24, 24),
    nodes: [
      // The way from here to the next point is a curve. It leaves towards the
      // `next` of this one, and arrives from the `prev` of the other one.
      DynamicNode(
        position: Offset.zero,
        prev: const Offset(0, 14),
        next: const Offset(14, 0),
      ),
      DynamicNode(
        position: const Offset(24, 24),
        prev: const Offset(24, 10),
        next: const Offset(10, 24),
      ),
    ],
  ),
);
```

Without a `prev` and a `next`, the line between two points is straight.

## Motion

The `motion` of the theme is a spring for everything: `StyleMotion.spring(duration: …, bounce: …)`. About 200 to 350 ms
and a bounce from 0 to 0.3 are right for an app. More than that is for one small thing, such as a mark that is set. A
`Style` can have a `motion` of its own, and so can each state, for the way there.

What opens has a `hidden` style, which says where it comes from. With this, dialogs come from below:

`dialog: Style(hidden: Style(offset: Offset(0, 40), opacity: 0))`

If somebody has asked their device for less motion, all of this only fades. You don't have to do anything for that.

## Texts of your own

Most texts are in a component, which has a style for them. For all others, two widgets are enough:

```dart
/// A title of your own, in the font of all other titles.
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, this.size = 22});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: StyledContainer(
      style: Style(
        textStyle: TextStyle(fontSize: size, fontWeight: FontWeight.w700),
      ).merge(StyledTheme.of(context).titles),
      child: Text(text),
    ),
  );
}

/// A text that is less important than the others.
class QuietText extends StatelessWidget {
  const QuietText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color;
    return Text(
      text,
      style: TextStyle(fontSize: 13, color: color?.withValues(alpha: 0.7)),
    );
  }
}
```

- **A font of your own** goes into the `pubspec.yaml`, and then into the `textStyle` of the theme. One that is only for
  titles goes into its `titles`.
- **On a page**, a `StyledSectionHeader` is the title of a part of it. The `Heading` is for what isn't that.

## Boxes of your own

A `StyledContainer` is a box with a `Style`. It knows itself whether a mouse is over it, whether somebody holds it down,
and whether something in it has the focus. All other states come from you:

```dart
/// A dot that turns into a star, and back again.
class FavoriteMark extends StatelessWidget {
  const FavoriteMark({super.key, required this.isOn});

  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final theme = StyledTheme.of(context);
    return StyledContainer(
      states: {if (isOn) WidgetState.selected},
      style: Style(
        width: 18,
        height: 18,
        color: theme.accentColor?.withValues(alpha: 0.25),
        shape: const CircleBorder(),
        selected: Style(
          color: theme.accentColor,
          shape: const StarShapeBorder(corners: 5, cornerRadius: 1),
          turns: 1,
          motion: const StyleMotion.spring(bounce: 0.4),
        ),
      ),
    );
  }
}
```

With `animations`, it does something on top of its style. Each of the `Keyframes` has a trigger that says when it
starts, and a timeline that says what it follows. This is a box that comes in as soon as somebody scrolls to it:

```dart
/// Comes in as soon as somebody scrolls to it.
class Revealed extends StatelessWidget {
  const Revealed({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => StyledContainer(
    animations: const [
      Keyframes([
        Style(opacity: 0, offset: Offset(0, 24)),
        Style(),
      ], trigger: StyleTrigger.visible(fraction: 0.2)),
    ],
    child: child,
  );
}
```

And this shakes a box each time that there is another mistake:

```dart
animations: [
  Keyframes(const [
    Style(),
    Style(offset: Offset(-8, 0)),
    Style(offset: Offset(8, 0)),
    Style(),
  ], trigger: StyleTrigger.change(mistakes)),
],
```

A timeline can also repeat something, or follow a scroll position, an animation, or anything else that changes. All of
them are in [style.md](style.md).

To do something on a tap, don't put a `GestureDetector` around a box, but put the box into a component: a `StyledCard`
or a `StyledButton` can look like anything, too.

## Drawings

What a `Style` can't describe, a `StylePainter` can draw. It is told how hovered, pressed or selected something is right
now, from 0 to 1, so it moves along with everything else:

```dart
/// Draws a line below a text while a mouse is over it.
class Underline extends StylePainter {
  const Underline(this.color);

  final Color color;

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    super.paintOver(canvas, box);
    final Size(:width, :height) = box.size;
    canvas.drawRect(
      Rect.fromLTWH(0, height - 2, width * box.hovered, 2),
      Paint()..color = color,
    );
  }

  @override
  bool operator ==(Object other) => other is Underline && other.color == color;

  @override
  int get hashCode => color.hashCode;
}

const underlined = StyledThemeData(
  plainButton: Style(painter: Underline(Color(0xFF0F766E))),
);
```

## Before you are done

- [ ] Fields, buttons, chips, switches, tabs, a menu, a dialog and a message look as if they belong together, light and
      dark.
- [ ] What is chosen can be told from what isn't, also without any color.
- [ ] Every text that you gave a color can be read on its background, with a contrast of at least 4.5.
- [ ] The line around a field can be seen, with a contrast of at least 3.
- [ ] No part has a corner, a line or a shadow that nothing else has, unless it should stand out.
