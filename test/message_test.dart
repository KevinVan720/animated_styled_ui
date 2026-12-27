import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

void main() {
  final bubble = find.byType(StyledMessageBubble);
  final sentAt = DateTime(2026, 11, 12, 18, 4);
  // The space in it never ends a line.
  const time = '6:04\u202FPM';

  /// The box around a text.
  Rect boxOf(WidgetTester tester, String text) => tester.getRect(
    find
        .ancestor(of: find.text(text), matching: find.byType(StyledContainer))
        .first,
  );

  Widget chat(
    List<Widget> messages, {
    TextDirection direction = TextDirection.ltr,
    double width = 400,
    double textScale = 1,
    StyledThemeData? theme,
  }) => app(
    direction: direction,
    textScale: textScale,
    theme: theme,
    SizedBox(
      width: width,
      child: Column(mainAxisSize: MainAxisSize.min, children: messages),
    ),
  );

  testWidgets('Own messages are at the end', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        chat(direction: direction, const [
          StyledMessageBubble(text: 'Hello', sender: 'Ana'),
          StyledMessageBubble(text: 'Hi', outgoing: true),
        ]),
      );
      final all = tester.getRect(find.byType(Column).first);
      final [other, own] = [boxOf(tester, 'Hello'), boxOf(tester, 'Hi')];
      if (direction == TextDirection.ltr) {
        expect([other.left, own.right], [all.left, all.right]);
      } else {
        expect([other.right, own.left], [all.right, all.left]);
      }
      // They are only as wide as their texts.
      expect(own.width, tester.getSize(find.text('Hi')).width + 24);
    }
  });

  testWidgets('A long message has four fifths of the width', (tester) async {
    for (final scale in [1.0, 2.0]) {
      for (final isOwn in [false, true]) {
        final text = 'word ' * 40;
        await tester.pumpWidget(
          chat(textScale: scale, [
            StyledMessageBubble(text: text, outgoing: isOwn),
          ]),
        );
        expect(boxOf(tester, text).width, lessThanOrEqualTo(320));
        expect(boxOf(tester, text).width, greaterThan(200));
      }
    }
  });

  testWidgets('A screen reader reads one sentence', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      chat([
        StyledMessageBubble(
          text: 'Are we still on?',
          sender: 'Ana',
          time: sentAt,
          status: RawChatStatus.sent,
        ),
        StyledMessageBubble(
          text: 'Yes, at six',
          outgoing: true,
          time: sentAt,
          status: RawChatStatus.read,
        ),
        // The name isn't shown again, but a screen reader needs it.
        const StyledMessageBubble(
          text: 'Great',
          sender: 'Ana',
          position: RawChatRunPosition.last,
          child: SizedBox(width: 40, height: 40),
        ),
      ]),
    );
    expect(
      tester.semantics.simulatedAccessibilityTraversal().map((n) => n.label),
      [
        'Ana, Are we still on?, $time',
        'You, Yes, at six, $time, Read',
        'Ana, Great',
      ],
    );
    semantics.dispose();
  });

  testWidgets('One that was not sent can be sent again', (tester) async {
    final semantics = tester.ensureSemantics();
    final log = <String>[];
    Widget page(RawChatStatus status, {bool canRetry = true}) => chat([
      StyledMessageBubble(
        text: 'I have the tickets',
        outgoing: true,
        // Everybody sees that something went wrong, also in a group.
        position: RawChatRunPosition.middle,
        status: status,
        onRetry: canRetry ? () => log.add('again') : null,
      ),
    ]);
    await tester.pumpWidget(page(RawChatStatus.sending));
    expect(find.byType(StyledButton), findsNothing);
    expect(find.text('Not sent'), findsNothing);
    await tester.pumpWidget(page(RawChatStatus.failed));
    await tester.pumpAndSettle();
    expect(find.text('Not sent'), findsOne);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.pressKey(LogicalKeyboardKey.tab);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(log, ['again', 'again']);
    expect(
      tester.heard('Try again'),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(tester.heard(RegExp('tickets')).label, contains('Not sent'));
    await tester.pumpWidget(page(RawChatStatus.failed, canRetry: false));
    await tester.pumpAndSettle();
    expect(find.byType(StyledButton), findsNothing);
    await tester.pumpWidget(page(RawChatStatus.sent));
    await tester.pumpAndSettle();
    expect(find.text('Not sent'), findsNothing);
    semantics.dispose();
  });

  testWidgets('A group has one name, one time and small corners', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      for (final isOwn in [false, true]) {
        await tester.pumpWidget(
          chat(direction: direction, [
            for (final (text, position) in const [
              ('One', RawChatRunPosition.first),
              ('Two', RawChatRunPosition.middle),
              ('Three', RawChatRunPosition.last),
              ('Four', RawChatRunPosition.single),
            ])
              StyledMessageBubble(
                text: text,
                outgoing: isOwn,
                position: position,
                sender: 'Ana',
                time: sentAt,
              ),
          ]),
        );
        await tester.pumpAndSettle();
        expect(find.text('Ana'), findsNWidgets(isOwn ? 0 : 2));
        expect(find.text(time), findsNWidgets(2));
        double space(String above, String below) =>
            boxOf(tester, below).top - boxOf(tester, above).bottom;
        expect(space('One', 'Two'), 2);
        expect(space('Two', 'Three'), 2);
        expect(space('Three', 'Four'), greaterThan(12));

        const round = Radius.circular(16), small = Radius.circular(4);
        final isRight = isOwn == (direction == TextDirection.ltr);
        BorderRadius corners(int index) {
          final shape = tester
              .looksIn(bubble.at(index))
              .map((look) => look.shape)
              .whereType<RoundedRectangleBorder>()
              .first;
          return shape.borderRadius.resolve(direction);
        }

        BorderRadius side(Radius top, Radius bottom) => isRight
            ? BorderRadius.only(
                topLeft: round,
                bottomLeft: round,
                topRight: top,
                bottomRight: bottom,
              )
            : BorderRadius.only(
                topLeft: top,
                bottomLeft: bottom,
                topRight: round,
                bottomRight: round,
              );
        expect(
          [for (var i = 0; i < 4; i++) corners(i)],
          [
            side(round, small),
            side(small, small),
            side(small, round),
            side(round, round),
          ],
        );
      }
    }
  });

  testWidgets('Corners of any kind get smaller in a group', (tester) async {
    Future<ShapeBorder?> shape(ShapeBorder shape) async {
      await tester.pumpWidget(
        chat([
          StyledMessageBubble(
            text: 'One',
            outgoing: true,
            position: RawChatRunPosition.first,
            style: Style(shape: shape),
          ),
        ]),
      );
      await tester.pumpAndSettle();
      return tester
          .looksIn(bubble)
          .map((look) => look.shape)
          .nonNulls
          .firstOrNull;
    }

    const side = BorderSide(color: red);
    expect(
      await shape(
        BeveledRectangleBorder(
          side: side,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      BeveledRectangleBorder(
        side: side,
        borderRadius: BorderRadius.circular(12)
            .copyWith(bottomRight: const Radius.circular(3)),
      ),
    );
    // There is nothing that could be smaller.
    expect(await shape(const StadiumBorder()), const StadiumBorder());
  });

  testWidgets('A new message of a group moves the time along', (tester) async {
    tester.resize(const Size(420, 420));
    Widget page({required bool hasMore}) => filmed(
      app(
        fontFamily: 'Roboto',
        Column(
          children: [
            StyledMessageBubble(
              text: 'One',
              outgoing: true,
              position: hasMore
                  ? RawChatRunPosition.first
                  : RawChatRunPosition.single,
              time: sentAt,
              status: RawChatStatus.sent,
            ),
            const Text('below'),
          ],
        ),
      ),
    );
    double place() => tester.getTopLeft(find.text('below')).dy;
    await tester.pumpWidget(page(hasMore: false));
    final start = place();
    final places = [start];
    final change = await film(
      tester,
      () => tester.pumpWidget(page(hasMore: true)),
      onFrame: (_) => places.add(place()),
    );
    expectSmooth(change, 'the group');
    expect(places.last, lessThan(start - 20));
    for (var i = 1; i < places.length; i++) {
      final step = (places[i] - places[i - 1]) / (places.last - start);
      expect(step, inInclusiveRange(0, 0.4), reason: '$places');
    }
  });

  testWidgets('A new status fades in', (tester) async {
    tester.resize(const Size(420, 420));
    Widget page(RawChatStatus status) => filmed(
      app(
        fontFamily: 'Roboto',
        Padding(
          padding: const EdgeInsets.all(20),
          child: StyledMessageBubble(
            text: 'One',
            outgoing: true,
            time: sentAt,
            status: status,
          ),
        ),
      ),
    );
    await tester.pumpWidget(page(RawChatStatus.sending));
    final place = tester.getRect(find.text('One'));
    for (final status in [
      RawChatStatus.delivered,
      RawChatStatus.read,
      RawChatStatus.failed,
    ]) {
      final change = await film(
        tester,
        () => tester.pumpWidget(page(status)),
        onFrame: (_) => expect(tester.getRect(find.text('One')).top, place.top),
      );
      expectSmooth(change, status.name);
      await tester.pumpAndSettle();
      expect(find.textContaining(time), findsOne);
    }
  });

  testWidgets('A style can tell own messages apart', (tester) async {
    const style = Style(
      color: yellow,
      selected: Style(color: green),
      error: Style(color: red),
    );
    for (final (isOwn, status, color) in [
      (false, null, yellow),
      (true, null, green),
      (true, RawChatStatus.failed, red),
      // There is nothing wrong with those of others.
      (false, RawChatStatus.failed, yellow),
    ]) {
      await tester.pumpWidget(
        chat([
          StyledMessageBubble(
            text: 'Hello',
            outgoing: isOwn,
            status: status,
            style: style,
          ),
        ]),
      );
      await tester.pumpAndSettle();
      expect(tester.lookIn(bubble).color, color);
      expect(
        contrast(tester.textStyleOf('Hello').color!, color),
        greaterThan(4.5),
      );
    }
  });

  testWidgets('One color is enough for own messages', (tester) async {
    await tester.pumpWidget(
      chat(theme: const StyledThemeData(messageBubble: Style(color: yellow)), [
        const StyledMessageBubble(text: 'Hello'),
        const StyledMessageBubble(text: 'Hi', outgoing: true),
      ]),
    );
    expect(tester.lookIn(bubble.first).color, yellow);
    expect(tester.lookIn(bubble.last).color, isNot(yellow));
    for (final (index, text) in ['Hello', 'Hi'].indexed) {
      final box = tester.lookIn(bubble.at(index)).color!;
      expect(contrast(tester.textStyleOf(text).color!, box), greaterThan(4.5));
    }
  });

  testWidgets('The names and times have a style, too', (tester) async {
    await tester.pumpWidget(
      chat([
        StyledMessageBubble(
          text: 'Hello',
          sender: 'Ana',
          time: sentAt,
          noteStyle: const Style(textStyle: TextStyle(color: green)),
        ),
      ]),
    );
    for (final text in ['Ana', time]) {
      expect(tester.textStyleOf(text).color, green);
      expect(tester.textStyleOf(text).fontSize, 12);
    }
  });

  testWidgets('It follows the clock of the device', (tester) async {
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: StyledMessageBubble(text: 'Hello', time: sentAt),
          ),
        ),
      ),
    );
    expect(find.text('18:04'), findsOne);
  });
}
