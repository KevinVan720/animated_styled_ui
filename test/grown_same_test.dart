@TestOn('vm')
library;

import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/grown.dart';
import 'support/pixels.dart';

/// Whatever has grown out of a card is the same in the end as without that: every
/// pixel of it, and everything that a screen reader finds.
///
/// More of it: `flutter test --dart-define=seeds=300 test/grown_same_test.dart`
void main() {
  const seeds = int.fromEnvironment('seeds', defaultValue: 24);

  for (var seed = 0; seed < seeds; seed++) {
    testWidgets('It is the same when it is open, $seed', (tester) async {
      EditableText.debugDeterministicCursor = true;
      addTearDown(() => EditableText.debugDeterministicCursor = false);
      final semantics = tester.ensureSemantics(), random = _Random(seed);
      tester.resize(
        random.oneOf(const [Size(400, 700), Size(800, 500), Size(340, 360)]),
      );
      // For example, a notch, and a keyboard that comes later.
      final edges = random.maybe(
        () => const FakeViewPadding(left: 20, top: 40, bottom: 30),
      );
      if (edges != null) {
        tester.view
          ..padding = edges
          ..viewPadding = edges;
      }
      final hasKeyboard = random.nextInt(4) == 0;
      final direction = random.oneOf(TextDirection.values);
      final textScale = random.oneOf(const [1.0, 1.6]);
      final theme = StyledThemeData(
        popups: random.maybe(random.style),
        sheet: random.maybe(random.style),
      );
      final open = random.opens();

      Future<(Pixels, String)> look({required bool morphs}) async {
        await tester.pumpWidget(
          pictured(
            app(
              key: ValueKey(morphs),
              isCentered: false,
              direction: direction,
              textScale: textScale,
              theme: theme,
              Align(
                alignment: const Alignment(-0.6, -0.5),
                child: Builder(
                  builder: (context) =>
                      cardThat(() => open(context, morphs: morphs)),
                ),
              ),
            ),
          ),
        );
        await tester.tap(card);
        await tester.pumpAndSettle();
        if (hasKeyboard) {
          tester.view.viewInsets = const FakeViewPadding(bottom: 180);
          await tester.pumpAndSettle();
        }
        expect(grown, morphs ? findsOne : findsNothing);
        // Not everything fits into every box. That has nothing to do with this.
        tester.takeException();
        final seen = await exactPicture(tester), heard = _heardIn(tester);
        tester.view.resetViewInsets();
        await tester.pump();
        return (seen, heard);
      }

      final (usual, usuallyHeard) = await look(morphs: false);
      final (seen, heard) = await look(morphs: true);
      // The cursor of a text field can be a part of a pixel beside its place.
      expect(seen.differencesTo(usual), lessThan(150));
      expect(heard, usuallyHeard);
      semantics.dispose();
    });
  }
}

/// Everything that a screen reader finds, and where. The numbers of the nodes
/// don't matter.
String _heardIn(WidgetTester tester) {
  final all = StringBuffer();
  void visit(SemanticsNode node, String space, Matrix4 way) {
    final to = way.clone();
    if (node.transform case final transform?) to.multiply(transform);
    final data = node.getSemanticsData();
    final Rect(:left, :top, :right, :bottom) = MatrixUtils.transformRect(
      to,
      node.rect,
    );
    all.writeln(
      '$space${data.role.name} "${data.label}" "${data.value}" '
      '${[left, top, right, bottom].map((side) => side.round())} '
      '${data.flagsCollection.toStrings()} ${data.actions}',
    );
    for (final child in node.debugListChildrenInOrder(
      DebugSemanticsDumpOrder.traversalOrder,
    )) {
      visit(child, '$space ', to);
    }
  }

  final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
  visit(owner.rootSemanticsNode!, '', Matrix4.identity());
  return '$all';
}

/// Makes up anything that can open.
class _Random {
  _Random(int seed) : _random = Random(seed);

  final Random _random;

  int nextInt(int max) => _random.nextInt(max);
  T oneOf<T>(List<T> all) => all[nextInt(all.length)];
  T? maybe<T>(T Function() value) => nextInt(4) == 0 ? value() : null;

  EdgeInsetsGeometry _space() => EdgeInsetsDirectional.fromSTEB(
    nextInt(40).toDouble(),
    nextInt(40).toDouble(),
    nextInt(40).toDouble(),
    nextInt(40).toDouble(),
  );

  Style style() => Style(
    margin: maybe(_space),
    padding: maybe(_space),
    width: maybe(() => oneOf(const [200, 700, double.infinity])),
    height: maybe(() => oneOf(const [200, 900, double.infinity])),
    minWidth: maybe(() => 250),
    maxWidth: maybe(() => 300),
    minHeight: maybe(() => 250),
    maxHeight: maybe(() => 300),
    color: maybe(() => oneOf(const [yellow, Color(0x88FFFFFF)])),
    gradient: maybe(() => const LinearGradient(colors: [yellow, green])),
    side: maybe(() => const BorderSide(color: red, width: 6)),
    shadows: maybe(() => const [BoxShadow(blurRadius: 20, spreadRadius: 4)]),
    outline: maybe(() => const BorderSide(color: green, width: 4)),
    shape: maybe(
      () => oneOf<ShapeBorder>(const [
        StadiumBorder(),
        BeveledRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        StarBorder(points: 9, innerRadiusRatio: 0.8),
      ]),
    ),
    clipBehavior: maybe(() => oneOf(const [Clip.none, Clip.hardEdge])),
    opacity: maybe(() => 0.8),
    offset: maybe(() => const Offset(12, -9)),
    scale: maybe(() => 0.9),
    turns: maybe(() => 0.03),
    selfAlignment: maybe(() => AlignmentDirectional.bottomEnd),
    childAlignment: maybe(() => AlignmentDirectional.bottomEnd),
    textStyle: maybe(() => const TextStyle(fontSize: 20, color: red)),
  );

  Widget _content({required bool isScrollable}) => oneOf<Widget>([
    const Text('Inside'),
    const SizedBox(height: 1500, child: Text('Inside')),
    const SizedBox(width: 2000, child: Text('Inside')),
    LayoutBuilder(
      builder: (_, room) =>
          SizedBox(height: 90, child: Text('Inside ${room.maxWidth.round()}')),
    ),
    const IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Inside'),
          SizedBox(width: 9, child: ColoredBox(color: red)),
          Text('two\nlines'),
        ],
      ),
    ),
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const StyledTextField(labelText: 'Name'),
        StyledListTile(title: const Text('Inside'), onPressed: () {}),
      ],
    ),
    if (!isScrollable) ...[
      ListView(
        shrinkWrap: true,
        children: [for (var i = 0; i < 40; i++) Text('Row $i')],
      ),
      const Column(
        children: [
          Text('Inside'),
          Expanded(
            child: ColoredBox(color: blue, child: SizedBox.expand()),
          ),
        ],
      ),
    ],
  ]);

  void Function(BuildContext context, {required bool morphs}) opens() {
    final look = style(), titleStyle = maybe(style);
    final title = oneOf(const [null, 'Title']);
    final isScrollable = _random.nextBool(), isAtEnd = _random.nextBool();
    final fractions = oneOf(const [
      null,
      [0.5, 1.0],
    ]);
    final content = _content(isScrollable: isScrollable);
    // Nobody sees the card behind it.
    const barrier = Color(0xFFDDDDDD);
    return oneOf([
      (context, {required morphs}) => showStyledDialog<void>(
        context: context,
        morphs: morphs,
        barrierColor: barrier,
        title: title,
        titleStyle: titleStyle,
        style: look,
        isScrollable: isScrollable,
        builder: (_) => content,
      ),
      (context, {required morphs}) => showStyledAlert<void>(
        context: context,
        morphs: morphs,
        barrierColor: barrier,
        title: 'Title',
        message: 'Something about it that takes a few lines',
        titleStyle: titleStyle,
        style: look,
        actions: const [
          StyledAlertAction(label: 'No'),
          StyledAlertAction(label: 'Yes'),
        ],
      ),
      (context, {required morphs}) => showStyledBottomSheet<void>(
        context: context,
        morphs: morphs,
        barrierColor: barrier,
        title: title,
        titleStyle: titleStyle,
        style: look,
        isScrollable: isScrollable,
        heightFractions: fractions,
        builder: (_) => content,
      ),
      (context, {required morphs}) => showStyledSideSheet<void>(
        context: context,
        morphs: morphs,
        barrierColor: barrier,
        title: title,
        titleStyle: titleStyle,
        style: look,
        isAtEnd: isAtEnd,
        isScrollable: isScrollable,
        builder: (_) => content,
      ),
      (context, {required morphs}) => showStyledActionSheet<void>(
        context: context,
        morphs: morphs,
        barrierColor: barrier,
        title: title,
        style: look,
        actions: const [
          StyledAlertAction(label: 'Share'),
          StyledAlertAction(label: 'Delete', isDestructiveAction: true),
        ],
      ),
      (context, {required morphs}) => showStyledCommandPalette(
        context: context,
        morphs: morphs,
        barrierColor: barrier,
        style: look,
        commands: [
          for (var i = 0; i < 12; i++)
            StyledCommand(label: 'Command $i', onPressed: () {}),
        ],
      ),
    ]);
  }
}
