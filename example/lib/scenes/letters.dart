import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../section.dart';
import '../shapes.dart';
import 'scene.dart';

/// An envelope opens into its letter, which is a page. The seal at the end of
/// that turns into a dialog, and comes back as what somebody has chosen there.
///
/// All of this is just `morphs: true`.
class LettersScene extends StatefulWidget {
  const LettersScene({super.key});

  @override
  State<LettersScene> createState() => _LettersSceneState();
}

class _LettersSceneState extends State<LettersScene> {
  /// The letter that somebody reads, and the answers to those they have read.
  Letter? _open;
  final _answers = <Letter, Sticker>{};

  Future<void> _read(Letter letter) async {
    if (_open == letter) return;
    setState(() => _open = letter);
    // First, there is something to see of the flap.
    await _wait(200);
    if (!mounted || _open != letter) return;
    await Navigator.push(
      context,
      StyledPageRoute<void>(
        morphs: true,
        builder: (context) => LetterPage(
          letter,
          answer: _answers[letter],
          onAnswer: (sticker) => setState(() => _answers[letter] = sticker),
        ),
      ),
    );
    // It closes as soon as the letter is back in it.
    if (mounted) await _wait(300);
    if (mounted && _open == letter) setState(() => _open = null);
  }

  /// Somebody who wants less motion doesn't have to wait for any.
  Future<void> _wait(int milliseconds) async {
    if (MediaQuery.disableAnimationsOf(context)) return;
    await Future<void>.delayed(Duration(milliseconds: milliseconds));
  }

  /// Where the letters are, as if somebody had dropped them.
  static const _places = [
    (Letter.lighthouse, Alignment(-1, -1), -0.012),
    (Letter.grandma, Alignment(1, -0.14), 0.014),
    (Letter.train, Alignment(-0.7, 1), -0.006),
  ];

  @override
  Widget build(BuildContext context) => Scene(
    title: 'Letters',
    about: 'Tap one. It opens into a page, and goes back into its envelope.',
    child: Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 6),
      child: SizedBox(
        height: 332,
        child: Stack(
          children: [
            for (final (letter, place, turns) in _places)
              Align(
                alignment: place,
                child: _envelope(letter, turns: turns),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _envelope(Letter letter, {required double turns}) {
    Envelope envelope({required bool isOpen}) => Envelope(
      open: isOpen ? 1 : 0,
      seal: letter.seal,
      sealColor: letter.sealColor,
    );
    final open = Style(painter: envelope(isOpen: true));
    return StyledCard(
      onPressed: () => _read(letter),
      style: Style(
        width: 200,
        height: 122,
        padding: const EdgeInsets.all(12),
        childAlignment: Alignment.bottomLeft,
        color: letter.color,
        side: BorderSide.none,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(5)),
        ),
        shadows: const [
          BoxShadow(
            color: Color(0x38000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
        clipBehavior: Clip.none,
        textStyle: const TextStyle(color: _ink, fontWeight: FontWeight.w600),
        turns: turns,
        painter: envelope(isOpen: _open == letter),
        motion: const StyleMotion.spring(duration: Duration(milliseconds: 420)),
        hovered: open,
        pressed: open,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Fitting(
              child: Text(letter.sender, semanticsLabel: letter.title),
            ),
          ),
          StyledContainer(
            hidden: !_answers.containsKey(letter),
            style: const Style(
              hidden: Style(opacity: 0, scale: 0, turns: -0.2),
              motion: StyleMotion.spring(
                duration: Duration(milliseconds: 420),
                bounce: 0.35,
              ),
            ),
            child: StickerImage(_answers[letter] ?? Sticker.heart, size: 26),
          ),
        ],
      ),
    );
  }
}

/// What can be read on paper.
const _ink = Color(0xFF3A3340);

/// All letters that have come today.
enum Letter {
  lighthouse(
    sender: 'Ada',
    color: Color(0xFFC9DDF0),
    sealColor: Color(0xFF2F5F9E),
    seal: Petals(count: 12, depth: 3),
    greeting: 'Hello from the lighthouse!',
    text:
        'We have counted the stairs twice. I say 217, and Ben says 219. '
        'Neither of us wants to go up again.\n\n'
        'Come and count them for us! You can have the room with the round '
        'window. In the evening, you can see the light go around, and it is '
        'never in your eyes.\n\n'
        'Bring good shoes.',
    end: 'Ada',
  ),
  grandma(
    sender: 'Grandma',
    color: Color(0xFFF2CFCB),
    sealColor: Color(0xFFB23A48),
    seal: Petals(count: 5, depth: 6),
    greeting: 'My dear,',
    text:
        'the plums are ripe, and nobody here can still climb the tree. I am '
        'not saying that you have to come. I am only saying that there will be '
        'cake.\n\n'
        'The cat has found your red glove, and now it is hers.',
    end: 'Grandma',
  ),
  train(
    sender: 'The night train',
    name: 'the night train',
    color: Color(0xFFE5D0A9),
    sealColor: Color(0xFF2E6B57),
    seal: Petals(count: 8, depth: 4),
    greeting: 'Dear passenger,',
    text:
        'somebody has left an umbrella in car 7. It is yellow, and there are '
        'ducks on it.\n\n'
        'If it is yours, please tell us. If it is not, please tell us, too. '
        'Then we will draw who may keep it.',
    end: 'The night train',
  );

  const Letter({
    required this.sender,
    String? name,
    required this.color,
    required this.sealColor,
    required this.seal,
    required this.greeting,
    required this.text,
    required this.end,
  }) : name = name ?? sender;

  final String sender;

  /// The same in a sentence.
  final String name;

  /// The color of the paper.
  final Color color;

  /// The wax that keeps the envelope closed.
  final Color sealColor;
  final ShapeBorder seal;

  final String greeting;
  final String text;
  final String end;

  String get title => 'A letter from $name';
}

/// What somebody can send as an answer.
enum Sticker {
  heart('A heart', Color(0xFFE5486D), Size(56, 52)),
  sun('A sun', Color(0xFFF2A81D), Size(60, 60)),
  flower('A flower', Color(0xFF9B5DE5), Size(58, 58)),
  cloud('A cloud', Color(0xFF4FA3D9), Size(64, 42));

  const Sticker(this.label, this.color, this.size);

  final String label;
  final Color color;
  final Size size;

  ShapeBorder get shape => switch (this) {
    heart => _heart,
    sun => _sun,
    flower => const Petals(count: 5, depth: 13),
    cloud => _cloud,
  };
}

final _heart = heart, _cloud = cloud, _sun = sun(60);

/// A sticker with its white edge.
class StickerImage extends StatelessWidget {
  const StickerImage(this.sticker, {super.key, required this.size});

  final Sticker sticker;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: FittedBox(
      child: StyledContainer(
        style: Style(
          width: sticker.size.width,
          height: sticker.size.height,
          color: sticker.color,
          shape: sticker.shape,
          outline: const BorderSide(color: Color(0xFFFFFFFF), width: 5),
        ),
      ),
    ),
  );
}

/// The letter that was in the envelope.
class LetterPage extends StatefulWidget {
  const LetterPage(
    this.letter, {
    super.key,
    required this.answer,
    required this.onAnswer,
  });

  final Letter letter;
  final Sticker? answer;
  final ValueChanged<Sticker> onAnswer;

  @override
  State<LetterPage> createState() => _LetterPageState();
}

class _LetterPageState extends State<LetterPage> {
  late Sticker? _answer = widget.answer;

  Future<void> _choose() async {
    final answer = await showStyledDialog<Sticker>(
      context: context,
      title: 'Send ${widget.letter.name} a sticker',
      morphs: true,
      builder: (context) => const _Stickers(),
    );
    if (answer == null || !mounted) return;
    setState(() => _answer = answer);
    widget.onAnswer(answer);
  }

  @override
  Widget build(BuildContext context) {
    final Letter(:color, :greeting, :text, :end) = widget.letter;
    final page = StyledTheme.of(context).pageColor!;
    return StyledScaffold(
      style: Style(color: Color.lerp(page, color, 0.24)),
      appBar: StyledAppBar(title: widget.letter.title),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24) + MediaQuery.paddingOf(context),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 18,
              children: [
                Heading(greeting, size: 24),
                Text(text, style: const TextStyle(fontSize: 17, height: 1.6)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        end,
                        style: const TextStyle(
                          fontSize: 17,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    _seal(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// It keeps its place, whatever its shape is.
  Widget _seal() {
    final answer = _answer, color = answer?.color ?? widget.letter.sealColor;
    final size = answer == null ? const Size(76, 76) : answer.size * 1.25;
    return SizedBox.square(
      dimension: 84,
      child: Center(
        child: StyledButton(
          onPressed: _choose,
          semanticLabel: answer == null
              ? 'Answer'
              : 'Your answer: ${answer.label.toLowerCase()}',
          style: Style(
            width: size.width,
            height: size.height,
            padding: EdgeInsets.zero,
            color: color,
            side: BorderSide.none,
            outline: BorderSide.none,
            shape: answer?.shape ?? widget.letter.seal,
            textStyle: const TextStyle(color: Color(0xFFFFFFFF)),
            shadows: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
            // Wax is a little higher at its edge.
            insetShadows: const [
              BoxShadow(
                color: Color(0x47FFFFFF),
                blurRadius: 5,
                offset: Offset(3, 3),
              ),
              BoxShadow(
                color: Color(0x38000000),
                blurRadius: 5,
                offset: Offset(-3, -3),
              ),
            ],
            motion: const StyleMotion.spring(
              duration: Duration(milliseconds: 460),
              bounce: 0.2,
            ),
          ),
          child: Icon(
            answer == null ? Icons.reply : Icons.check,
            size: 26,
            color: const Color(0xFFFFFFFF),
          ),
        ),
      ),
    );
  }
}

class _Stickers extends StatelessWidget {
  const _Stickers();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final sticker in Sticker.values)
          Flexible(
            child: StyledButton(
              onPressed: () => Navigator.pop(context, sticker),
              semanticLabel: sticker.label,
              style: Style(
                width: sticker.size.width,
                height: sticker.size.height,
                minWidth: 0,
                minHeight: 0,
                padding: EdgeInsets.zero,
                color: sticker.color,
                side: BorderSide.none,
                shadows: const [],
                shape: sticker.shape,
                hovered: const Style(scale: 1.12, turns: 0.02),
                pressed: const Style(scale: 0.92),
              ),
              child: const SizedBox(),
            ),
          ),
      ],
    ),
  );
}

/// The back of an envelope: the flap with its seal, and the sheet that comes out
/// when that opens.
class Envelope extends StylePainter {
  const Envelope({
    required this.open,
    required this.seal,
    required this.sealColor,
  });

  /// How open it is, from 0 to 1.
  final double open;
  final ShapeBorder seal;
  final Color sealColor;

  static const _sealSize = 34.0;

  @override
  void paint(Canvas canvas, StyledBox box) {
    super.paint(canvas, box);
    final Size(:width, :height) = box.size;
    final paper = box.style.color!;
    Color darker(double share) =>
        Color.lerp(paper, const Color(0xFF3A2F45), share)!;

    // Only as much of it as there is of the box.
    canvas
      ..save()
      ..clipPath(
        Path()..addRect(Rect.fromLTRB(-9, -height, width + 9, height)),
      );

    // The flap turns around its upper edge. From the back, it is lighter.
    final turn = cos(pi * open), deep = height * 0.6;
    if (turn < 0) {
      _drawFlap(canvas, width, deep * turn, darker(0.12));
      // The sheet comes out behind the front, and in front of the flap.
      final rise = height * 0.34 * -turn;
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          width * 0.07,
          -rise,
          width * 0.93,
          0.5,
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFFFFDF8),
      );
      final line = Paint()
        ..color = const Color(0x403A2F45)
        ..strokeWidth = 1.5;
      for (var y = 12.0; y < rise - 3; y += 9) {
        canvas.drawLine(
          Offset(width * 0.15, y - rise),
          Offset(width * (y < 13 ? 0.45 : 0.85), y - rise),
          line,
        );
      }
    }

    // Where the paper is folded.
    final fold = Paint()
      ..color = darker(0.14)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final middle = Offset(width / 2, height * 0.52);
    canvas
      ..drawLine(Offset(2, height - 2), middle, fold)
      ..drawLine(Offset(width - 2, height - 2), middle, fold);

    if (turn >= 0) {
      _drawFlap(canvas, width, deep * turn, darker(0.05), hasShadow: true);
      // It is squeezed together with the flap.
      canvas
        ..save()
        ..translate(width / 2, (deep - 6) * turn)
        ..scale(1, turn);
      final place = Rect.fromCenter(
        center: Offset.zero,
        width: _sealSize,
        height: _sealSize,
      );
      canvas
        ..drawPath(seal.getOuterPath(place), Paint()..color = sealColor)
        ..drawCircle(
          Offset.zero,
          _sealSize * 0.27,
          Paint()
            ..color = const Color(0x59FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        )
        ..restore();
    }
    canvas.restore();
  }

  /// A triangle with a round tip, which is [deep] below the upper edge.
  void _drawFlap(
    Canvas canvas,
    double width,
    double deep,
    Color color, {
    bool hasShadow = false,
  }) {
    final path = Path()
      ..moveTo(2, 0)
      ..lineTo(width / 2 - 14, deep * 0.88)
      ..quadraticBezierTo(width / 2, deep * 1.06, width / 2 + 14, deep * 0.88)
      ..lineTo(width - 2, 0)
      ..close();
    if (hasShadow) {
      canvas.drawPath(
        path.shift(const Offset(0, 1.5)),
        Paint()
          ..color = const Color(0x33000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  StylePainter? lerpTo(StylePainter next, double t) =>
      next is Envelope && next.seal == seal && next.sealColor == sealColor
      ? Envelope(
          open: lerpDouble(open, next.open, t)!,
          seal: seal,
          sealColor: sealColor,
        )
      : null;

  @override
  bool operator ==(Object other) =>
      other is Envelope &&
      other.open == open &&
      other.seal == seal &&
      other.sealColor == sealColor;

  @override
  int get hashCode => Object.hash(open, seal, sealColor);
}
