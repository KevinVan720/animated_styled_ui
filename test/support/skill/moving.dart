import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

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

/// Shakes each time that somebody has typed a wrong code.
class CodeForm extends StatefulWidget {
  const CodeForm({super.key});

  @override
  State<CodeForm> createState() => _CodeFormState();
}

class _CodeFormState extends State<CodeForm> {
  int mistakes = 0;

  @override
  Widget build(BuildContext context) => StyledContainer(
    animations: [
      Keyframes(const [
        Style(),
        Style(offset: Offset(-8, 0)),
        Style(offset: Offset(8, 0)),
        Style(),
      ], trigger: StyleTrigger.change(mistakes)),
    ],
    child: StyledOtpField(
      labelText: 'Code of the trip',
      length: 4,
      onCompleted: (code) {
        if (code != '1234') setState(() => mistakes++);
      },
    ),
  );
}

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
