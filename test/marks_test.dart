import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';
import 'support/fonts.dart';
import 'support/photo.dart';

/// A picture that comes when the test wants it to, or doesn't come at all.
class _LatePhoto extends Photo {
  _LatePhoto(super.color);

  final _loading = Completer<void>();
  bool _isThere = false;

  /// How often it was asked for.
  int requests = 0;

  @override
  Future<ImageInfo> get arrival {
    requests++;
    return _isThere ? super.arrival : _loading.future.then((_) => draw());
  }

  void arrive() {
    _isThere = true;
    _loading.complete();
  }

  void fail() => _loading.completeError(Exception('There is no picture.'));
}

void main() {
  setUpAll(loadFonts);

  /// Everything that a screen reader says.
  List<String> said(WidgetTester tester) => [
    for (final node in find.semantics.byLabel(RegExp('.')).evaluate())
      node.label,
  ];

  group('StyledTag', () {
    Style look(WidgetTester tester) => tester.lookIn(find.byType(StyledTag));

    testWidgets('says something, and has an icon', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(const StyledTag(label: 'Draft', icon: Icon(homeIcon))),
      );
      expect(said(tester), ['Draft']);
      expect(
        tester.getRect(find.byType(Icon)).right,
        lessThan(tester.getRect(find.text('Draft')).left),
      );
      await tester.pumpWidget(
        app(
          direction: TextDirection.rtl,
          const StyledTag(label: 'Draft', icon: Icon(homeIcon)),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(Icon)).left,
        greaterThan(tester.getRect(find.text('Draft')).right),
      );
      semantics.dispose();
    });

    testWidgets('has the color of its tone', (tester) async {
      final fills = <Color>{}, texts = <Color>{};
      for (final tone in StyledTone.values) {
        await tester.pumpWidget(app(StyledTag(label: 'Draft', tone: tone)));
        await tester.pumpAndSettle();
        fills.add(look(tester).color!);
        texts.add(tester.textStyleOf('Draft').color!);
      }
      // Without another color in the theme, the accent is that of the texts.
      expect(fills, hasLength(StyledTone.values.length));
      expect(texts, hasLength(greaterThanOrEqualTo(4)));
    });

    testWidgets('has a look of its own', (tester) async {
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(tag: Style(color: blue)),
          const StyledTag(
            label: 'Draft',
            style: Style(shape: StadiumBorder()),
          ),
        ),
      );
      expect(look(tester).color, blue);
      expect(look(tester).shape, const StadiumBorder());
      expect(tester.textStyleOf('Draft').color, const Color(0xFFFFFFFF));
    });

    testWidgets('grows with a new text', (tester) async {
      Widget page(String label) => app(StyledTag(label: label));
      await tester.pumpWidget(page('Draft'));
      double width() => tester.getSize(find.byType(StyledTag)).width;
      final before = width();
      await tester.pumpWidget(page('Published'));
      expect(width(), before);
      await tester.pump(const Duration(milliseconds: 60));
      final between = width();
      await tester.pumpAndSettle();
      expect(between, inExclusiveRange(before, width()));
      expect(find.text('Draft'), findsNothing);
    });
  });

  group('StyledBadge', () {
    final badge = find.byType(StyledBadge);
    const child = SizedBox.square(key: ValueKey('child'), dimension: 40);

    /// Where it is, seen from the middle of its child.
    Offset placeIn(WidgetTester tester) =>
        tester.getCenter(find.byType(Hug).last) -
        tester.getCenter(find.byKey(const ValueKey('child')));

    testWidgets('has a number, and not too large a one', (tester) async {
      for (final (count, max, text) in [
        (1, 99, '1'),
        (99, 99, '99'),
        (100, 99, '99+'),
        (100, 999, '100'),
        (12, 9, '9+'),
      ]) {
        await tester.pumpWidget(app(StyledBadge(count: count, max: max)));
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
      }
    });

    testWidgets('is a dot without a number', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(const StyledBadge()));
      expect(tester.getSize(badge), const Size(8, 8));
      expect(said(tester), isEmpty);
      // The sizes in a theme are for numbers.
      await tester.pumpWidget(
        app(
          theme: const StyledThemeData(
            badge: Style(minWidth: 30, minHeight: 30, padding: EdgeInsets.zero),
          ),
          const StyledBadge(style: Style(width: 12), semanticLabel: 'Online'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(badge), const Size(12, 8));
      expect(said(tester), ['Online']);
      semantics.dispose();
    });

    testWidgets('says its number, or what that means', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(const StyledBadge(count: 120)));
      expect(said(tester), ['99+']);
      await tester.pumpWidget(
        app(
          const StyledBadge(
            count: 120,
            semanticLabel: '120 new messages',
            child: Text('Mail'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        said(tester).join(' '),
        allOf(contains('120 new'), isNot(contains('99'))),
      );
      expect(said(tester).join(' '), contains('Mail'));
      semantics.dispose();
    });

    testWidgets('is a circle around one digit of any size', (tester) async {
      for (final (scale, size) in [(1.0, 11.0), (2.0, 11.0), (1.0, 20.0)]) {
        await tester.pumpWidget(
          app(
            fontFamily: 'Roboto',
            textScale: scale,
            StyledBadge(
              count: 1,
              style: Style(textStyle: TextStyle(fontSize: size)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final Size(:width, :height) = tester.getSize(badge);
        expect(width, closeTo(height, 1));
        expect(height, greaterThanOrEqualTo(18));
      }
      // The letters of a test are wider.
    }, skip: kIsWeb);

    testWidgets('never hides an icon, however large letters are', (
      tester,
    ) async {
      Future<Size> sizeOf({required double scale, Widget? child}) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(textScale: scale, StyledBadge(count: 2, child: child)),
        );
        await tester.pumpAndSettle();
        return tester.getSize(
          find.ancestor(of: find.text('2'), matching: find.byType(MovingBox)),
        );
      }

      // Alone, it grows with them. An icon stays as large as it is.
      final [small, large, veryLarge] = [
        for (final scale in [1.0, 2.0, 3.0]) await sizeOf(scale: scale),
      ];
      expect(large.height, greaterThan(small.height * 1.5));
      expect(veryLarge.height, greaterThan(large.height * 1.3));
      final [onIcon, atMost, stillAtMost] = [
        for (final scale in [1.0, 2.0, 3.0])
          await sizeOf(scale: scale, child: child),
      ];
      expect(onIcon, small);
      expect(atMost.height, inExclusiveRange(small.height, large.height * 0.8));
      expect(stillAtMost, atMost);
    });

    testWidgets('is at the corner of its child, and takes no space', (
      tester,
    ) async {
      Widget page({
        TextDirection direction = TextDirection.ltr,
        Style? style,
        int count = 3,
      }) => app(
        direction: direction,
        StyledBadge(count: count, style: style, child: child),
      );
      Offset place() => placeIn(tester);

      await tester.pumpWidget(page());
      expect(tester.getSize(badge), const Size(40, 40));
      final start = place();
      expect(start.dx, greaterThan(10));
      expect(start.dy, lessThan(-10));

      await tester.pumpWidget(page(direction: TextDirection.rtl));
      await tester.pumpAndSettle();
      expect(place(), offsetMoreOrLessEquals(Offset(-start.dx, start.dy)));

      await tester.pumpWidget(
        page(style: const Style(selfAlignment: Alignment.bottomLeft)),
      );
      await tester.pumpAndSettle();
      expect(place(), offsetMoreOrLessEquals(-start.scale(1, 1)));

      await tester.pumpWidget(page(style: const Style(offset: Offset(5, 7))));
      await tester.pumpAndSettle();
      expect(place(), offsetMoreOrLessEquals(start + const Offset(5, 7)));

      // A longer number grows away from the child.
      double left() => tester.getRect(find.byType(Hug).last).left;
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      final before = left();
      await tester.pumpWidget(page(count: 5000));
      await tester.pumpAndSettle();
      expect(left(), closeTo(before, 0.6));
    });

    testWidgets('is at another corner at once without motion', (tester) async {
      Widget page(Alignment corner) => app(
        disableAnimations: true,
        StyledBadge(
          count: 3,
          style: Style(selfAlignment: corner),
          child: child,
        ),
      );
      await tester.pumpWidget(page(Alignment.topRight));
      final start = placeIn(tester);
      await tester.pumpWidget(page(Alignment.bottomLeft));
      expect(placeIn(tester), offsetMoreOrLessEquals(-start));
    });

    testWidgets('leaves a tap to its child', (tester) async {
      var count = 0;
      await tester.pumpWidget(
        app(
          StyledBadge(
            count: 3,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => count++,
              child: child,
            ),
          ),
        ),
      );
      await tester.tapAt(
        tester.getRect(find.byType(GestureDetector)).topRight +
            const Offset(-2, 2),
      );
      expect(count, 1);
    });

    testWidgets('comes and goes without a jump', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final hasChild in [false, true]) {
        Widget page(int count) => filmed(
          app(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('A'),
                StyledBadge(count: count, child: hasChild ? child : null),
                const Text('B'),
              ],
            ),
          ),
        );
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(page(0));
        double space() =>
            tester.getRect(find.text('B')).left -
            tester.getRect(find.text('A')).right;
        expect(space(), hasChild ? 40 : 0);
        expect(find.text('0'), findsNothing);
        expectSmooth(
          await film(tester, () => tester.pumpWidget(page(3))),
          'A badge appears',
        );
        expect(space(), hasChild ? 40 : closeTo(23, 3));
        expect(find.text('3'), findsOneWidget);
        final going = await film(tester, () async {
          await tester.pumpWidget(page(0));
          // It keeps its number, but nobody hears it anymore.
          await tester.pump(const Duration(milliseconds: 1));
          expect(find.text('3'), findsOneWidget);
          expect(said(tester), isNot(contains('3')));
        });
        expectSmooth(going, 'A badge goes away');
        await tester.pumpAndSettle();
        expect(space(), hasChild ? 40 : 0);
        expect(find.text('3'), findsNothing);
      }
      semantics.dispose();
    });

    testWidgets('can come back before it is gone', (tester) async {
      Widget page(int count) => app(StyledBadge(count: count));
      await tester.pumpWidget(page(3));
      await tester.pumpWidget(page(0));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(page(4));
      await tester.pumpAndSettle();
      expect(find.text('4'), findsOneWidget);
      expect(tester.getSize(badge).height, 18);
    });

    testWidgets('only fades for somebody who wants less motion', (
      tester,
    ) async {
      tester.wantLessMotion();
      Widget page(int count) => app(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StyledBadge(count: count),
            const Text('B'),
          ],
        ),
      );
      await tester.pumpWidget(page(0));
      await tester.pumpWidget(page(3));
      final place = tester.getRect(find.text('B'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('B')), place);
    });
  });

  group('StyledAvatar', () {
    final avatar = find.byType(StyledAvatar);

    testWidgets('has the first letters of a name in any language', (
      tester,
    ) async {
      for (final (name, letters) in [
        ('Ada Lovelace', 'AL'),
        ('ada king lovelace', 'AL'),
        ('Madonna', 'M'),
        ('  Émile   Zola ', 'ÉZ'),
        // The accent is a character of its own here.
        ('E\u0301mile Zola', 'E\u0301Z'),
        ('Grace Hopper (she/her)', 'GH'),
        ('"Doc" Brown', 'DB'),
        ('3 Friends', '3F'),
        ('Łukasz Żak', 'ŁŻ'),
        ('Ελένη Παπαδοπούλου', 'ΕΠ'),
        ('Анна Каренина', 'АК'),
        ('דוד לוי', 'דל'),
        ('محمد علي', 'م\u200Cع'),
        ('山田 太郎', '山太'),
        ('김민준', '김'),
        ('अमित शर्मा', 'अश'),
        // A vowel that is written first belongs to the letter after it.
        ('เปรม ใจดี', 'ปจ'),
        ('გიორგი მელაძე', 'გმ'),
        ('🦊', '🦊'),
        ('', ''),
      ]) {
        await tester.pumpWidget(app(StyledAvatar(name: name)));
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<Text>(
                find.descendant(of: avatar, matching: find.byType(Text)),
              )
              .single
              .data,
          letters,
          reason: name,
        );
      }
    });

    testWidgets('has the capital letters of its language', (tester) async {
      Widget page(Locale locale) => app(
        Localizations.override(
          context: tester.element(find.byType(SizedBox).first),
          locale: locale,
          child: const StyledAvatar(name: 'ilker'),
        ),
      );
      await tester.pumpWidget(app(const SizedBox()));
      await tester.pumpWidget(page(const Locale('tr')));
      expect(find.text('İ'), findsOneWidget);
    });

    testWidgets('says the whole name, and only that', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final widget in const [
        StyledAvatar(name: 'Ada Lovelace'),
        StyledAvatar(name: 'Ada Lovelace', image: Photo(blue)),
        StyledAvatar(
          name: 'Ada Lovelace',
          child: Icon(homeIcon, semanticLabel: 'Home'),
        ),
      ]) {
        await tester.pumpWidget(app(widget));
        await tester.pumpAndSettle();
        expect(said(tester), ['Ada Lovelace']);
        expect(
          tester.heard('Ada Lovelace'),
          isSemantics(label: 'Ada Lovelace', isImage: true),
        );
      }
      semantics.dispose();
    });

    testWidgets('has the size that it gets, also with larger texts', (
      tester,
    ) async {
      for (final scale in [1.0, 2.0]) {
        for (final size in [24.0, 40.0, 96.0]) {
          await tester.pumpWidget(
            app(
              fontFamily: 'Roboto',
              textScale: scale,
              StyledAvatar(name: 'Willy Wonka', size: size),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.getSize(avatar), Size.square(size));
          final letters = tester.getRect(find.text('WW'));
          expect(letters.width, inInclusiveRange(size * 0.4, size * 0.9));
          expect(
            letters.center,
            offsetMoreOrLessEquals(tester.getCenter(avatar), epsilon: 1),
          );
        }
      }
    });

    testWidgets('can have something else in place of the letters', (
      tester,
    ) async {
      for (final size in [40.0, 80.0]) {
        await tester.pumpWidget(
          app(
            StyledAvatar(
              name: 'Support',
              size: size,
              child: const Icon(homeIcon),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('S'), findsNothing);
        expect(tester.getSize(find.byType(Icon)).width, 49);
        expect(
          tester.getRect(find.byType(Icon)).width,
          closeTo(size * 0.49, 1),
        );
        expect(
          tester.getCenter(find.byType(Icon)),
          offsetMoreOrLessEquals(tester.getCenter(avatar)),
        );
      }
      await tester.pumpWidget(
        app(const StyledAvatar(name: 'Support', child: Text('24h'))),
      );
      await tester.pumpAndSettle();
      expect(find.text('24h'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('has letters as large as its style says', (tester) async {
      await tester.pumpWidget(
        app(
          const StyledAvatar(
            name: 'Ada Lovelace',
            style: Style(textStyle: TextStyle(fontSize: 11)),
          ),
        ),
      );
      expect(tester.getRect(find.text('AL')).size, const Size(22, 11));
    });

    testWidgets('fades to its picture', (tester) async {
      final photo = _LatePhoto(blue);
      await tester.pumpWidget(
        filmed(app(StyledAvatar(name: 'Ada', size: 100, image: photo))),
      );
      await tester.pumpAndSettle();
      const middle = Offset(400, 300), edge = Offset(400, 255);
      expect(await colorAt(tester, middle), isNot(blue));

      photo.arrive();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final between = await colorAt(tester, edge);
      await tester.pumpAndSettle();
      expect(between, isNot(blue));
      for (final place in [middle, edge]) {
        expect(await colorAt(tester, place), blue);
      }
    });

    testWidgets('has its letters if there is no picture', (tester) async {
      final photo = _LatePhoto(blue);
      await tester.pumpWidget(
        filmed(app(StyledAvatar(name: 'Ada', size: 100, image: photo))),
      );
      photo.fail();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('A'), findsOneWidget);
      expect(await colorAt(tester, const Offset(400, 255)), isNot(blue));

      // Nobody asks for it again and again while something else changes.
      expect(photo.requests, 1);
      for (final size in [90.0, 80.0]) {
        await tester.pumpWidget(
          filmed(app(StyledAvatar(name: 'Ada', size: size, image: photo))),
        );
        await tester.pumpAndSettle();
      }
      expect(photo.requests, 1);
    });

    testWidgets('keeps a picture until there is a new one, but only of the '
        'same person', (tester) async {
      Widget page(String name, ImageProvider? image) =>
          filmed(app(StyledAvatar(name: name, size: 100, image: image)));
      Future<Color> color() => colorAt(tester, const Offset(400, 255));

      await tester.pumpWidget(page('Ada', const Photo(blue)));
      await tester.pumpAndSettle();
      expect(await color(), blue);
      final green2 = _LatePhoto(green);
      await tester.pumpWidget(page('Ada', green2));
      await tester.pumpAndSettle();
      expect(await color(), blue);
      green2.arrive();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(await color(), green);

      // Nobody has the face of somebody else, not even for a moment.
      final red2 = _LatePhoto(red);
      await tester.pumpWidget(page('Bob', red2));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(await color(), isNot(green));
      expect(find.text('B'), findsOneWidget);
      red2.arrive();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(await color(), red);

      await tester.pumpWidget(page('Bob', null));
      await tester.pumpAndSettle();
      expect(await color(), isNot(red));
    });
  });

  group('StyledAvatarGroup', () {
    const names = ['Ada', 'Bob', 'Cleo', 'Dan', 'Eve', 'Finn'];
    final group = find.byType(StyledAvatarGroup);

    Widget people(
      List<String> names, {
      int max = 4,
      String? semanticLabel,
      TextDirection direction = TextDirection.ltr,
    }) => app(
      direction: direction,
      StyledAvatarGroup(
        max: max,
        semanticLabel: semanticLabel,
        avatars: [for (final name in names) StyledAvatar(name: name)],
      ),
    );

    // The round boxes in it.
    final discs = find.byWidgetPredicate(
      (widget) =>
          widget is StyledContainer && widget.style.shape is CircleBorder,
    );
    double left(WidgetTester tester, String text) => tester
        .getRect(find.ancestor(of: find.text(text), matching: discs))
        .left;

    testWidgets('shows some, and how many others there are', (tester) async {
      await tester.pumpWidget(people(names.sublist(0, 4)));
      expect(find.text('D'), findsOneWidget);
      expect(find.textContaining('+'), findsNothing);
      // Each one covers a fifth of the one before it.
      expect(tester.getSize(group), const Size(40 + 3 * 32, 40));
      expect(left(tester, 'B') - left(tester, 'A'), 32);

      await tester.pumpWidget(people(names));
      await tester.pumpAndSettle();
      expect(find.text('E'), findsNothing);
      expect(find.text('+2'), findsOneWidget);
      expect(tester.getSize(group), const Size(40 + 4 * 32, 40));

      await tester.pumpWidget(people(names, max: 1));
      await tester.pumpAndSettle();
      expect(find.text('+5'), findsOneWidget);
      expect(find.text('B'), findsNothing);
    });

    testWidgets('never covers a letter', (tester) async {
      Future<List<double>> ways(
        List<StyledAvatar> avatars,
        List<String> letters,
      ) async {
        await tester.pumpWidget(app(StyledAvatarGroup(avatars: avatars)));
        await tester.pumpAndSettle();
        // There is a line around the next one.
        for (final (index, text) in letters.indexed.skip(1)) {
          final last = tester.getRect(find.text(letters[index - 1])).right;
          expect(left(tester, text) - 2 - last, greaterThan(0.99));
        }
        return [
          for (final (index, text) in letters.indexed.skip(1))
            left(tester, text) - left(tester, letters[index - 1]),
        ];
      }

      // The widest letters decide for everybody.
      final [first, second, third] = await ways(
        const [
          StyledAvatar(name: 'Ada'),
          StyledAvatar(name: 'Willy Wonka'),
          StyledAvatar(name: 'Bob'),
          StyledAvatar(name: 'Cleo'),
        ],
        ['A', 'WW', 'B', 'C'],
      );
      expect(first, greaterThan(35));
      expect(second, closeTo(first, 0.01));
      expect(third, closeTo(first, 0.01));

      // Nobody is on top of the last one, and nobody sees the letters below a
      // picture.
      expect(
        await ways(
          const [
            StyledAvatar(name: 'Ada'),
            StyledAvatar(name: 'Bob'),
            StyledAvatar(name: 'Willy Wonka'),
          ],
          ['A', 'B', 'WW'],
        ),
        [32, 32],
      );
      await tester.pumpWidget(
        app(
          const StyledAvatarGroup(
            avatars: [
              StyledAvatar(name: 'Willy Wonka', image: Photo(blue)),
              StyledAvatar(name: 'Bob'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(left(tester, 'B') - left(tester, 'WW'), 32);

      // Somebody can also have other letters, or some with another size.
      await ways(
        const [
          StyledAvatar(name: 'Support', child: Text('24h')),
          StyledAvatar(name: 'Bob'),
        ],
        ['24h', 'B'],
      );
      await ways(
        const [
          StyledAvatar(
            name: 'Willy Wonka',
            style: Style(textStyle: TextStyle(fontSize: 18)),
          ),
          StyledAvatar(name: 'Bob'),
        ],
        ['WW', 'B'],
      );
    });

    testWidgets('begins at the right for a language from the right', (
      tester,
    ) async {
      await tester.pumpWidget(people(names, direction: TextDirection.rtl));
      expect(left(tester, 'A') - left(tester, 'B'), 32);
      expect(left(tester, '+2'), tester.getRect(group).left);
    });

    testWidgets('says all names, or what somebody else says', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(people(names));
      expect(said(tester), ['Ada, Bob, Cleo, Dan, Eve, Finn']);
      await tester.pumpWidget(people(names, semanticLabel: '6 members'));
      expect(said(tester), ['6 members']);
      semantics.dispose();
    });

    testWidgets('makes room for somebody who comes or goes', (tester) async {
      await tester.pumpWidget(people(['Ada', 'Cleo']));
      final before = tester.getSize(group);
      await tester.pumpWidget(people(['Ada', 'Bob', 'Cleo']));
      final ways = <double>[];
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        ways.add(left(tester, 'C') - left(tester, 'A'));
      }
      expect(ways.first, closeTo(32, 4));
      expect(ways.last, 64);
      for (final (index, way) in ways.indexed.skip(1)) {
        expect((way - ways[index - 1]).abs(), lessThan(8));
      }

      await tester.pumpWidget(people(['Ada', 'Cleo']));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('B'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('B'), findsNothing);
      expect(tester.getSize(group), before);
    });

    testWidgets('can have two people with the same name', (tester) async {
      await tester.pumpWidget(people(['Ada', 'Ada', 'Bob']));
      expect(find.text('A'), findsNWidgets(2));
      await tester.pumpWidget(people(['Ada', 'Bob']));
      await tester.pumpAndSettle();
      expect(find.text('A'), findsOneWidget);
      await tester.pumpWidget(people([]));
      await tester.pumpAndSettle();
      expect(tester.getSize(group).width, 0);
    });

    testWidgets('counts up and down', (tester) async {
      await tester.pumpWidget(people(names, max: 2));
      expect(find.text('+4'), findsOneWidget);
      await tester.pumpWidget(people(names.sublist(0, 5), max: 2));
      await tester.pumpAndSettle();
      expect(find.text('+3'), findsOneWidget);
      expect(find.text('+4'), findsNothing);
    });

    testWidgets('gives its style to everybody', (tester) async {
      await tester.pumpWidget(
        app(
          StyledAvatarGroup(
            max: 1,
            style: const Style(color: blue),
            avatars: [for (final name in names) StyledAvatar(name: name)],
          ),
        ),
      );
      expect(
        [
          for (final disc in tester.widgetList<StyledContainer>(discs))
            disc.style.color,
        ],
        [blue, blue],
      );
    });

    testWidgets('changes at once for somebody who wants less motion', (
      tester,
    ) async {
      tester.wantLessMotion();
      await tester.pumpWidget(people(['Ada', 'Cleo']));
      await tester.pumpWidget(people(['Ada', 'Bob', 'Cleo']));
      final place = left(tester, 'C');
      await tester.pumpAndSettle();
      expect(left(tester, 'C'), place);
    });
  });
}
