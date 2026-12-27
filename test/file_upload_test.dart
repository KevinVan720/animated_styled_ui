import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/film.dart';

/// A box for files, and a list of them.
void main() {
  final upload = find.byType(StyledFileUpload);
  final button = find.byType(StyledButton);
  const beach = StyledUploadFile(name: 'beach.jpg', bytes: 2400000);
  const notes = StyledUploadFile(name: 'notes.pdf', bytes: 512);
  const song = StyledUploadFile(name: 'song.mp3');

  /// The row of a file.
  Finder row(String name) => find.widgetWithText(FieldBox, name);
  Finder cross(String name) => find.bySemanticsLabel('Remove $name');

  Widget photos({
    VoidCallback? onPressed,
    bool isDragging = false,
    List<StyledUploadFile> files = const [],
    ValueChanged<StyledUploadFile>? onRemoved,
    String? errorText,
    FocusNode? focusNode,
    Style? style,
    Style? fileStyle,
  }) => StyledFileUpload(
    onPressed: onPressed,
    buttonLabel: 'Choose',
    labelText: 'Photos',
    hintText: 'Drop them here',
    helperText: 'Up to 10 MB.',
    errorText: errorText,
    isDragging: isDragging,
    files: files,
    onRemoved: onRemoved,
    focusNode: focusNode,
    style: style,
    fileStyle: fileStyle,
  );

  /// Some files that somebody can remove.
  Widget removable(List<StyledUploadFile> files, {FocusNode? focusNode}) =>
      Keeper(
        files,
        builder: (files, onChanged) => photos(
          onPressed: () {},
          focusNode: focusNode,
          files: files,
          onRemoved: (file) => onChanged(
            [...files]..removeWhere((other) => identical(other, file)),
          ),
        ),
      );

  List<String> names(WidgetTester tester) => [
    for (final file in tester.kept<List<StyledUploadFile>>()) file.name,
  ];

  /// The box of the upload, which is around its button.
  Style zoneIn(WidgetTester tester) =>
      tester.looksIn(upload).firstWhere((look) => look.painter is DashedBorder);

  testWidgets('A tap on the button or beside it chooses a file', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(app(photos(onPressed: () => taps++)));
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    await tester.tap(find.text('Drop them here'));
    await tester.pumpAndSettle();
    expect(taps, 2);
    final zone = tester.getRect(
      find.ancestor(of: button, matching: find.byType(GestureDetector)).last,
    );
    await tester.tapAt(zone.topLeft + const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(taps, 3);
    // But nothing below or above it does.
    await tester.tap(find.text('Up to 10 MB.'), warnIfMissed: false);
    await tester.tap(find.text('Photos'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(taps, 3);
  });

  testWidgets('A keyboard comes to the button', (tester) async {
    var taps = 0;
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(photos(onPressed: () => taps++, focusNode: node)),
    );
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(node.hasPrimaryFocus, isTrue);
    expect(tester.lookIn(button).outline, isNotNull);
    await tester.pressKey(LogicalKeyboardKey.enter);
    await tester.pressKey(LogicalKeyboardKey.space);
    expect(taps, 2);
    node.unfocus();
    await tester.pumpAndSettle();
    // The label belongs to it.
    await tester.tap(find.text('Photos'));
    await tester.pumpAndSettle();
    expect(node.hasPrimaryFocus, isTrue);
    expect(taps, 2);
  });

  testWidgets('It shows a mouse and a finger', (tester) async {
    await tester.pumpWidget(app(photos(onPressed: () {})));
    final usual = zoneIn(tester);
    final mouse = await tester.hover(find.text('Drop them here'));
    final hovered = zoneIn(tester);
    expect(hovered.side!.color.a, greaterThan(usual.side!.color.a));
    await mouse.down(tester.getCenter(find.text('Drop them here')));
    await tester.pump(const Duration(milliseconds: 200));
    final pressed = zoneIn(tester);
    expect(pressed.color!.a, greaterThan(hovered.color!.a));
    await mouse.up();
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(zoneIn(tester), usual);
    // A tap that turns into something else.
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Drop them here')),
      kind: PointerDeviceKind.touch,
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(zoneIn(tester).color, isNot(usual.color));
    await finger.cancel();
    await tester.pumpAndSettle();
    expect(zoneIn(tester), usual);
    // One on the button is one on the button only.
    final other = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 200));
    expect(zoneIn(tester), usual);
    await other.up();
    await tester.pumpAndSettle();
  });

  testWidgets('It shows a file that is over it', (tester) async {
    await tester.pumpWidget(app(photos(onPressed: () {})));
    final usual = zoneIn(tester);
    await tester.pumpWidget(app(photos(onPressed: () {}, isDragging: true)));
    final dragged = zoneIn(tester);
    expect(dragged.side, isNot(usual.side));
    expect(dragged.color, isNot(usual.color));
    // Also if something was wrong with the last one.
    await tester.pumpWidget(
      app(photos(onPressed: () {}, isDragging: true, errorText: 'Too large.')),
    );
    expect(zoneIn(tester).side, dragged.side);
    await tester.pumpWidget(
      app(
        photos(
          onPressed: () {},
          isDragging: true,
          style: const Style(dragged: Style(color: green)),
        ),
      ),
    );
    expect(zoneIn(tester).color, green);
    await tester.pumpAndSettle();
  });

  testWidgets('Without a function, it is disabled', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(photos()));
    await tester.tap(find.text('Drop them here'), warnIfMissed: false);
    await tester.tap(find.text('Choose'), warnIfMissed: false);
    await tester.pressKey(LogicalKeyboardKey.tab);
    expect(tester.lookIn(button).outline, isNull);
    expect(
      tester.heard(RegExp('Choose')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    // The button is only as pale as all others.
    expect(zoneIn(tester).opacity, isNull);
    expect(tester.lookIn(button).opacity, 0.4);
    semantics.dispose();
  });

  testWidgets('A screen reader hears everything once', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(photos(onPressed: () {})));
    final choose = tester.heard(RegExp('Choose'));
    expect(
      choose,
      isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
    );
    expect(choose.label, allOf(contains('Photos'), contains('Drop them here')));
    expect(choose.hint, contains('Up to 10 MB.'));
    for (final text in ['Photos', 'Drop them here', 'Choose']) {
      expect(find.semantics.byLabel(RegExp(text)), findsOne, reason: text);
    }
    await tester.pumpWidget(
      app(photos(onPressed: () {}, errorText: 'Please add a photo.')),
    );
    await tester.pumpAndSettle();
    final wrong = tester.heard(RegExp('Choose'));
    expect(wrong.hint, contains('Please add a photo.'));
    expect(
      wrong.getSemanticsData().validationResult,
      SemanticsValidationResult.invalid,
    );
    expect(zoneIn(tester).side!.color, isNot(ink));
    semantics.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('Each file shows how it is doing', (tester) async {
    final semantics = tester.ensureSemantics();
    Widget file(StyledUploadFile file) =>
        app(photos(onPressed: () {}, files: [file], onRemoved: (_) {}));
    final bar = find.byType(StyledProgressBar);

    await tester.pumpWidget(file(song));
    expect(tester.heard('song.mp3').label, 'song.mp3');
    expect(bar, findsNothing);

    await tester.pumpWidget(
      file(
        const StyledUploadFile(
          name: 'song.mp3',
          bytes: 2400000,
          progress: 0.25,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2.4 MB'), findsOne);
    expect(tester.widget<StyledProgressBar>(bar).value, 0.25);
    final loading = tester.heard(RegExp('^song.mp3'));
    expect(loading.label, 'song.mp3\n2.4 MB');
    expect(loading.value, '25%');
    expect(loading, isSemantics(isLiveRegion: false));

    // Nobody has to look at a full bar.
    await tester.pumpWidget(
      file(
        const StyledUploadFile(name: 'song.mp3', bytes: 2400000, progress: 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(tester.heard(RegExp('^song.mp3')).value, isEmpty);

    await tester.pumpWidget(
      file(
        const StyledUploadFile(
          name: 'song.mp3',
          bytes: 2400000,
          progress: 0.5,
          errorText: 'No connection.',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    expect(find.text('2.4 MB'), findsNothing);
    final wrong = tester.heard(RegExp('^song.mp3'));
    expect(wrong.label, 'song.mp3\nNo connection.');
    expect(wrong, isSemantics(isLiveRegion: true));
    expect(
      tester.lookIn(row('song.mp3')).side!.color,
      tester.textStyleOf('No connection.').color,
    );
    semantics.dispose();
  });

  testWidgets('There can be something else than its size', (tester) async {
    Widget file({String? detailText, String? errorText}) => photos(
      onPressed: () {},
      files: [
        StyledUploadFile(
          name: 'beach.jpg',
          bytes: 2400000,
          detailText: detailText,
          errorText: errorText,
        ),
      ],
    );
    await tester.pumpWidget(app(file()));
    expect(find.text('2.4 MB'), findsOne);
    await tester.pumpWidget(app(file(detailText: '2.4 MB · Maya')));
    await tester.pumpAndSettle();
    expect(find.text('2.4 MB'), findsNothing);
    expect(find.text('2.4 MB · Maya'), findsOne);
    await tester.pumpWidget(
      app(file(detailText: '2.4 MB · Maya', errorText: 'Too large.')),
    );
    await tester.pumpAndSettle();
    expect(find.text('2.4 MB · Maya'), findsNothing);
    expect(find.text('Too large.'), findsOne);
  });

  group('A file that can be opened', () {
    late List<String> opened;
    setUp(() => opened = []);

    StyledUploadFile openable(String name, {double? progress, String? error}) =>
        StyledUploadFile(
          name: name,
          detailText: 'From Maya',
          progress: progress,
          errorText: error,
          onPressed: () => opened.add(name),
        );
    final all = [for (final name in 'abc'.split('')) openable('$name.jpg')];

    testWidgets('is a button, and so is its cross', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(removable(all)));
      await tester.tap(find.text('b.jpg'));
      await tester.tapAt(tester.getTopLeft(row('b.jpg')) + const Offset(9, 9));
      await tester.pumpAndSettle();
      expect(opened, ['b.jpg', 'b.jpg']);
      await tester.tap(cross('b.jpg'));
      await tester.pumpAndSettle();
      expect(opened, hasLength(2));
      expect(names(tester), ['a.jpg', 'c.jpg']);

      final heard = tester.heard(RegExp('^a.jpg'));
      expect(heard.label, 'a.jpg\nFrom Maya');
      expect(
        heard,
        isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
      );
      expect(
        tester.heard('Remove a.jpg'),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(find.semantics.byLabel(RegExp('a.jpg')), findsNWidgets(2));
      semantics.dispose();
    });

    testWidgets('also says how it is doing', (tester) async {
      final semantics = tester.ensureSemantics();
      Widget file(StyledUploadFile file) =>
          app(photos(onPressed: () {}, files: [file]));
      await tester.pumpWidget(file(openable('a.jpg', progress: 0.25)));
      final loading = tester.heard(RegExp('^a.jpg'));
      expect(loading.value, '25%');
      expect(loading, isSemantics(isButton: true, isLiveRegion: false));
      expect(loading.getSemanticsData().role, SemanticsRole.none);
      await tester.pumpWidget(file(openable('a.jpg', error: 'Too large.')));
      await tester.pumpAndSettle();
      final wrong = tester.heard(RegExp('^a.jpg'));
      expect(wrong.label, 'a.jpg\nToo large.');
      expect(wrong.value, isEmpty);
      expect(wrong, isSemantics(isButton: true, isLiveRegion: true));
      semantics.dispose();
    });

    testWidgets('shows a mouse and a finger, but not on the cross', (
      tester,
    ) async {
      await tester.pumpWidget(app(removable(all)));
      final remove = find.descendant(
        of: row('a.jpg'),
        matching: find.byType(InnerButton),
      );
      final usual = tester.lookIn(row('a.jpg'));
      final usualCross = tester.lookIn(remove);
      final mouse = await tester.hover(find.text('a.jpg'));
      final hovered = tester.lookIn(row('a.jpg'));
      expect(hovered.overlayColor!.a, greaterThan(0));
      expect(tester.lookIn(remove), usualCross);
      await mouse.down(tester.getCenter(find.text('a.jpg')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        tester.lookIn(row('a.jpg')).overlayColor!.a,
        greaterThan(hovered.overlayColor!.a),
      );
      await mouse.up();
      expect(opened, ['a.jpg']);

      await mouse.moveTo(tester.getCenter(remove));
      await tester.pumpAndSettle();
      expect(tester.lookIn(row('a.jpg')), usual);
      expect(tester.lookIn(remove), isNot(usualCross));
      await mouse.down(tester.getCenter(remove));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.lookIn(row('a.jpg')), usual);
      await mouse.cancel();
      await mouse.moveTo(tester.getCenter(find.text('a.jpg')));
      await tester.pumpAndSettle();
      expect(tester.lookIn(row('a.jpg')), hovered);
    });

    testWidgets('gets the focus before its cross', (tester) async {
      await tester.pumpWidget(app(removable(all)));
      final usual = tester.lookIn(row('a.jpg'));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(row('a.jpg')), isNot(usual));
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(opened, ['a.jpg']);
      await tester.pressKey(LogicalKeyboardKey.tab);
      expect(tester.lookIn(row('a.jpg')), usual);
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(names(tester), ['b.jpg', 'c.jpg']);
      expect(opened, ['a.jpg']);
      // Now it is on the next cross.
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(names(tester), ['c.jpg']);
    });

    testWidgets('passes the focus on when the app removes it', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      Widget files(List<StyledUploadFile> files, {bool canRemove = true}) =>
          app(
            photos(
              onPressed: () {},
              files: files,
              onRemoved: canRemove ? (_) {} : null,
              focusNode: node,
            ),
          );
      await tester.pumpWidget(files(all));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pumpWidget(files(all.sublist(1)));
      await tester.pumpAndSettle();
      await tester.pressKey(LogicalKeyboardKey.enter);
      expect(opened, ['b.jpg']);
      // Nobody can open the next one, but remove it.
      await tester.pumpWidget(files(const [beach]));
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'Remove beach.jpg',
      );
      await tester.pumpWidget(files(const [notes], canRemove: false));
      await tester.pumpAndSettle();
      expect(node.hasPrimaryFocus, isTrue);
    });

    testWidgets('can still be on its way before that', (tester) async {
      Widget file(StyledUploadFile file) =>
          photos(onPressed: () {}, files: [file], onRemoved: (_) {});
      Widget page(StyledUploadFile shown) => filmed(
        app(
          fontFamily: 'Roboto',
          Padding(padding: const EdgeInsets.all(40), child: file(shown)),
        ),
      );
      const loading = StyledUploadFile(
        name: 'a.jpg',
        detailText: 'From Maya',
        progress: 0.9,
      );
      await showFilmed(tester, file(loading));
      await tester.pressKey(LogicalKeyboardKey.tab);
      await tester.pressKey(LogicalKeyboardKey.tab);
      final node = FocusManager.instance.primaryFocus!;
      expect(node.debugLabel, 'Remove a.jpg');
      final height = tester.getSize(row('a.jpg')).height;
      await tester.pumpWidget(page(openable('a.jpg', progress: 1)));
      // Its bar closes.
      await tester.pump(const Duration(milliseconds: 32));
      final next = tester.getSize(row('a.jpg')).height;
      expect(next, inExclusiveRange(height - 8, height));
      await tester.pumpAndSettle();
      expect(node.hasPrimaryFocus, isTrue);
      await tester.tap(find.text('a.jpg'));
      expect(opened, ['a.jpg']);
    });
  });

  testWidgets('It can have a picture instead of an icon', (tester) async {
    await tester.pumpWidget(
      app(
        photos(
          onPressed: () {},
          files: const [
            StyledUploadFile(
              name: 'beach.jpg',
              leading: SizedBox(key: ValueKey('picture'), width: 40),
            ),
            song,
          ],
        ),
      ),
    );
    final picture = find.byKey(const ValueKey('picture'));
    expect(find.descendant(of: row('beach.jpg'), matching: picture), findsOne);
    StyledGlyph iconIn(String name) => tester.widget(
      find.descendant(of: row(name), matching: find.byType(StyledGlyph)),
    );
    expect(iconIn('song.mp3').role, StyledGlyph.file);
    expect(
      tester.getTopLeft(find.text('beach.jpg')).dx,
      tester.getRect(picture).right + 8,
    );
  });

  testWidgets('Each file can be removed', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(removable(const [beach, notes, song])));
    await tester.tap(cross('notes.pdf'));
    await tester.pump();
    expect(names(tester), ['beach.jpg', 'song.mp3']);
    // It is still closing, but nobody can remove it again, or hear it.
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('notes.pdf'), findsOne);
    expect(find.semantics.byLabel(RegExp('notes.pdf')), findsNothing);
    await tester.tapAt(
      tester.getCenter(cross('notes.pdf'), warnIfMissed: false),
    );
    expect(names(tester), ['beach.jpg', 'song.mp3']);
    await tester.pumpAndSettle();
    expect(find.text('notes.pdf'), findsNothing);
    await tester.tap(cross('beach.jpg'));
    await tester.pumpAndSettle();
    expect(names(tester), ['song.mp3']);

    await tester.pumpWidget(app(photos(onPressed: () {}, files: [song])));
    await tester.pumpAndSettle();
    expect(cross('song.mp3'), findsNothing);
    semantics.dispose();
  });

  testWidgets('Files can have the same name', (tester) async {
    final semantics = tester.ensureSemantics();
    const first = StyledUploadFile(name: 'image.jpg', bytes: 1000);
    const second = StyledUploadFile(name: 'image.jpg', bytes: 2000);
    await tester.pumpWidget(app(removable(const [first, beach, second])));
    expect(find.text('image.jpg'), findsNWidgets(2));
    await tester.tap(cross('image.jpg').last);
    await tester.pumpAndSettle();
    expect(tester.kept<List<StyledUploadFile>>(), [first, beach]);
    semantics.dispose();
  });

  testWidgets('The focus goes to the next file, and back to the button', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(removable(const [beach, notes, song], focusNode: node)),
    );
    Future<void> expectFocusIn(String name) async {
      final focus = FocusManager.instance.primaryFocus!.context!;
      expect(
        find.descendant(
          of: row(name),
          matching: find.byElementPredicate((element) => element == focus),
        ),
        findsOne,
        reason: name,
      );
    }

    for (var i = 0; i < 3; i++) {
      await tester.pressKey(LogicalKeyboardKey.tab);
    }
    await expectFocusIn('notes.pdf');
    await tester.pressKey(LogicalKeyboardKey.enter);
    await expectFocusIn('song.mp3');
    await tester.pressKey(LogicalKeyboardKey.enter);
    // The last one was gone, so it is the one before that.
    await expectFocusIn('beach.jpg');
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(names(tester), isEmpty);
    expect(node.hasPrimaryFocus, isTrue);
  });

  testWidgets('The focus stays where it is if another file goes', (
    tester,
  ) async {
    Widget files(List<StyledUploadFile> files) =>
        app(photos(onPressed: () {}, files: files, onRemoved: (_) {}));
    await tester.pumpWidget(files(const [beach, notes, song]));
    for (var i = 0; i < 3; i++) {
      await tester.pressKey(LogicalKeyboardKey.tab);
    }
    final node = FocusManager.instance.primaryFocus;
    await tester.pumpWidget(files(const [song, notes]));
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus, node);
    // Nobody can remove a file any more.
    await tester.pumpWidget(app(photos(onPressed: () {}, files: const [song])));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('A file makes space for itself, and closes its gap', (
    tester,
  ) async {
    final below = GlobalKey();
    Widget files(List<StyledUploadFile> files) => app(
      isCentered: false,
      Align(
        alignment: Alignment.topCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            photos(onPressed: () {}, files: files),
            SizedBox(key: below, height: 10),
          ],
        ),
      ),
    );
    double place() => tester.getTopLeft(find.byKey(below)).dy;
    Future<void> expectToMove(List<StyledUploadFile> next) async {
      final start = place();
      final places = [start];
      await tester.pumpWidget(files(next));
      places.add(place());
      while (tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
        places.add(place());
      }
      final way = (places.last - start).abs();
      expect(way, greaterThan(40));
      for (var i = 1; i < places.length; i++) {
        expect((places[i] - places[i - 1]).abs(), lessThan(way * 0.4));
      }
    }

    await tester.pumpWidget(files(const [beach]));
    await tester.pumpAndSettle();
    await expectToMove(const [beach, notes]);
    await expectToMove(const [notes]);
    await expectToMove(const []);
  });

  for (final direction in TextDirection.values) {
    final isRtl = direction == TextDirection.rtl;
    testWidgets('A name keeps the order of its letters (${direction.name})', (
      tester,
    ) async {
      const english = 'beach (2).jpg', arabic = 'صورة (2).jpg';
      await tester.pumpWidget(
        app(
          direction: direction,
          photos(
            onPressed: () {},
            onRemoved: (_) {},
            files: const [
              StyledUploadFile(name: english),
              StyledUploadFile(name: arabic),
              StyledUploadFile(name: '2024'),
            ],
          ),
        ),
      );
      TextDirection orderOf(String name) => tester
          .renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(name),
              matching: find.byType(RichText),
            ),
          )
          .textDirection;
      expect(orderOf(english), TextDirection.ltr);
      expect(orderOf(arabic), TextDirection.rtl);
      expect(orderOf('2024'), direction);
      for (final name in [english, arabic, '2024']) {
        final all = tester.getRect(row(name));
        final text = tester.getRect(find.text(name));
        // An icon before it, and the cross behind it.
        final start = isRtl ? all.right - text.right : text.left - all.left;
        expect(start, 12 + 18 + 8, reason: name);
      }
    });
  }

  testWidgets('Long names have space at any size', (tester) async {
    tester.resize(const Size(320, 1400));
    const long =
        'A very long name of a file from the last summer, when we were at the '
        'sea for the first time (final version 2).jpg';
    await tester.pumpWidget(
      app(
        textScale: 2,
        Padding(
          padding: const EdgeInsets.all(16),
          child: photos(
            onPressed: () {},
            onRemoved: (_) {},
            files: const [
              StyledUploadFile(name: long, bytes: 2400000, progress: 0.3),
              StyledUploadFile(name: 'a.jpg', errorText: long),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // It has two lines, and its error has as many as it needs.
    expect(
      tester.getSize(find.text(long).last).height,
      greaterThan(tester.getSize(find.text(long).first).height),
    );
    expect(tester.getSize(find.text(long).first).height, 2 * 28);
  });

  testWidgets('It has a width where nothing limits it', (tester) async {
    await tester.pumpWidget(
      app(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            photos(onPressed: () {}, files: const [song]),
          ],
        ),
      ),
    );
    expect(tester.getSize(upload).width, 240);
    expect(tester.getSize(row('song.mp3')).width, 240);
    // Otherwise, it is as wide as it can be.
    await tester.pumpWidget(app(photos(onPressed: () {}, files: const [song])));
    expect(tester.getSize(row('song.mp3')).width, 800);
    // Unless a style says something else.
    await tester.pumpWidget(
      app(
        photos(
          onPressed: () {},
          files: const [song],
          style: const Style(width: 300),
          fileStyle: const Style(maxWidth: 200),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(row('song.mp3')).width, 200);
  });

  testWidgets('Every part of it has a style', (tester) async {
    await tester.pumpWidget(
      app(
        StyledFileUpload(
          onPressed: () {},
          buttonLabel: 'Choose',
          hintText: 'Drop them here',
          files: const [
            StyledUploadFile(name: 'beach.jpg', bytes: 512),
            StyledUploadFile(name: 'notes.pdf', errorText: 'Too large.'),
          ],
          style: const Style(
            color: yellow,
            textStyle: TextStyle(fontSize: 20),
            painter: StylePainter(),
          ),
          hintStyle: const Style(textStyle: TextStyle(color: blue)),
          buttonStyle: const Style(color: green),
          fileStyle: const Style(
            margin: EdgeInsets.only(top: 20),
            textStyle: TextStyle(color: green),
            error: Style(textStyle: TextStyle(color: red)),
          ),
          helperStyle: const Style(
            padding: EdgeInsets.all(30),
            textStyle: TextStyle(fontSize: 11),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final zone = tester.lookIn(upload);
    expect(zone.color, yellow);
    expect(zone.painter, const StylePainter());
    expect(tester.textStyleOf('Drop them here').color, blue);
    expect(tester.textStyleOf('Drop them here').fontSize, 20);
    expect(tester.lookIn(button).color, green);
    expect(tester.textStyleOf('beach.jpg').color, green);
    expect(tester.textStyleOf('notes.pdf').color, red);
    expect(tester.textStyleOf('512 B').fontSize, 11);
    expect(tester.textStyleOf('Too large.').fontSize, 11);
    final first = tester.getRect(row('beach.jpg'));
    final second = tester.getRect(row('notes.pdf'));
    expect(second.top - first.bottom, 20);
    // The padding of a help below the box isn't in the rows.
    expect(
      tester.getTopLeft(find.text('512 B')).dx,
      tester.getTopLeft(find.text('beach.jpg')).dx,
    );
  });

  testWidgets('Its label says that it is required', (tester) async {
    final semantics = tester.ensureSemantics();
    Future<void> show({String? labelText, String? semanticLabel}) async {
      await tester.pumpWidget(
        app(
          StyledFileUpload(
            onPressed: () {},
            buttonLabel: 'Choose',
            labelText: labelText,
            labelStyle: const Style(textStyle: TextStyle(fontSize: 22)),
            semanticLabel: semanticLabel,
            required: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(labelText: 'Photos');
    final label = find.textContaining('Photos');
    expect(tester.getSize(label).height, 22);
    expect(tester.heard(RegExp('Photos, required')), isNotNull);
    await show(semanticLabel: 'Pictures');
    expect(label, findsNothing);
    expect(tester.heard(RegExp('Pictures')), isNotNull);
    semantics.dispose();
  });

  testWidgets('A form goes to its button if there is no file', (tester) async {
    final form = GlobalKey<RawFormState>(), node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      app(
        RawForm(
          key: form,
          child: RawFormField<List<String>>(
            focusNode: node,
            initialValue: const [],
            validator: (names) => names!.isEmpty ? 'Please add one.' : null,
            builder: (field) => photos(
              onPressed: () => field.didChange([...field.value!, 'beach.jpg']),
              focusNode: node,
              errorText: field.errorText,
              files: [
                for (final name in field.value!) StyledUploadFile(name: name),
              ],
            ),
          ),
        ),
      ),
    );
    form.currentState!.submit();
    await tester.pumpAndSettle();
    expect(find.text('Please add one.'), findsOne);
    expect(node.hasPrimaryFocus, isTrue);
    await tester.pressKey(LogicalKeyboardKey.enter);
    expect(find.text('beach.jpg'), findsOne);
    form.currentState!.submit();
    await tester.pumpAndSettle();
    expect(find.text('Please add one.'), findsNothing);
  });

  testWidgets('Its hint fades into another one', (tester) async {
    Widget box(String hint, {required bool isDragging}) => StyledFileUpload(
      onPressed: () {},
      buttonLabel: 'Choose',
      hintText: hint,
      isDragging: isDragging,
    );
    await showFilmed(tester, box('Drop a photo here', isDragging: false));
    final change = await film(tester, () async {
      await tester.pumpWidget(
        filmed(
          app(
            fontFamily: 'Roboto',
            Padding(
              padding: const EdgeInsets.all(40),
              child: box('Let it go', isDragging: true),
            ),
          ),
        ),
      );
    });
    expectSmooth(change, 'A file over it');
    expect(find.text('Drop a photo here'), findsNothing);
  });
}
