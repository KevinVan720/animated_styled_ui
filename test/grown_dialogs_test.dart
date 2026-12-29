// Dialogs, sheets and pages that grow out of what somebody has just pressed.

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialPageRoute;

import 'support/app.dart';
import 'support/drawn.dart';
import 'support/grown.dart';
import 'support/pixels.dart';
import 'support/seen.dart';

void main() {
  final openDialog = growing['A dialog']!, openPage = growing['A page']!;

  for (final MapEntry(key: name, value: open) in growing.entries) {
    testWidgets('$name comes out of a card, and goes back into it', (
      tester,
    ) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        pageWith((context) => cardThat(() => open(context, morphs: true))),
      );
      final start = tester.openerOf(card);
      final before = await exactPicture(tester);

      await tester.tap(card);
      await tester.pump();
      final opening = await tester.followBox(), end = tester.grownRect;
      expect(end.height, greaterThan(60));
      expectWay(opening, start, end);
      expect(inside, findsOne);

      tester.close();
      await tester.pump();
      // The last frame is one before it gets there.
      final closing = await tester.followBox();
      expectWay([...closing, start], end, start);
      expect((closing.last.center - start.center).distance, lessThan(4));
      expect(inside, findsNothing);
      expect((await exactPicture(tester)).differencesTo(before), 0);
      expect(tester.takeException(), isNull);
    });

    for (final direction in TextDirection.values) {
      testWidgets('$name is all there on its way, also beside its place, '
          '${direction.name}', (tester) async {
        // For example, a dialog in a wide window doesn't get to this card.
        tester.resize(const Size(900, 500));
        await tester.pumpWidget(
          pageWith(
            (context) => cardThat(() => open(context, morphs: true)),
            alignment: const Alignment(-0.95, 0.8),
            direction: direction,
          ),
        );
        final start = tester.openerOf(card);
        await tester.tap(card);
        await tester.pumpAndSettle();
        tester.close();
        var frames = 0;
        await tester.everyFrame(() async {
          final picture = await exactPicture(tester);
          final box = tester.any(grown) ? tester.grownRect : start;
          if (box.width > start.width * 1.2) return;
          frames++;
          for (final place in [box.topLeft, box.topRight, box.bottomRight]) {
            final color = picture.at(Offset.lerp(place, box.center, 0.15)!);
            expect(HSVColor.fromColor(color).hue, closeTo(48, 8));
            expect(HSVColor.fromColor(color).saturation, greaterThan(0.6));
          }
        });
        expect(frames, greaterThan(3));
      });
    }

    testWidgets('$name only goes behind something once', (tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        pageWith(
          (context) => Stack(
            alignment: Alignment.center,
            children: [
              cardThat(() => open(context, morphs: true)),
              const IgnorePointer(
                child: SizedBox.square(
                  dimension: 40,
                  child: ColoredBox(color: green),
                ),
              ),
            ],
          ),
          theme: const StyledThemeData(
            motion: StyleMotion.spring(
              duration: Duration(milliseconds: 300),
              bounce: 0.5,
            ),
          ),
        ),
      );
      final place = tester.openerOf(card).center;
      expect((await exactPicture(tester)).at(place), green);
      await tester.tap(card);
      await tester.pumpAndSettle();
      tester.close();
      final seen = <Color>[];
      await tester.everyFrame(
        () async => seen.add((await exactPicture(tester)).at(place)),
      );
      final start = seen.indexOf(green);
      expect(start, greaterThan(5));
      expect(seen[start - 1], yellow);
      expect(seen.skip(start), everyElement(green));
    });

    testWidgets('$name does not come out of its button again', (tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        pageWith(
          (context) => cardThat(() => open(context, morphs: true)),
          theme: const StyledThemeData(
            motion: StyleMotion.spring(
              duration: Duration(milliseconds: 300),
              bounce: 0.5,
            ),
          ),
        ),
      );
      final start = tester.openerOf(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      tester.close();
      var frames = 0;
      await tester.everyFrame(() async {
        if (!tester.any(grown)) return;
        // It bounces there, but it has got back to it.
        final open = tester.widget<GrowingPopup>(grown).open.value;
        if (frames > 0 || open <= 0) {
          frames++;
          expect(tester.grownRect, isAt(start));
        }
      });
      expect(frames, greaterThan(5));
    });

    testWidgets('$name only does so if somebody wants that', (tester) async {
      tester.resize(const Size(400, 700));
      final isPage = name == 'A page';
      for (final (morphs, inTheme, expected) in [
        (null, false, false),
        // A page would do so everywhere, also from a tab of the app.
        (null, true, !isPage),
        (false, true, false),
        (true, false, true),
      ]) {
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: pageWith(
              (context) => cardThat(() => open(context, morphs: morphs)),
              theme: StyledThemeData(popupsMorph: inTheme),
            ),
          ),
        );
        await tester.tap(card);
        await tester.pumpAndSettle();
        expect(inside, findsOne);
        expect(grown, expected ? findsOne : findsNothing);
      }
    });

    testWidgets('$name only appears if somebody wants less motion', (
      tester,
    ) async {
      tester.resize(const Size(400, 700));
      Widget app({required bool disableAnimations}) => pageWith(
        (context) => cardThat(() => open(context, morphs: true)),
        disableAnimations: disableAnimations,
      );
      await tester.pumpWidget(app(disableAnimations: true));
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(grown, findsNothing);
      tester.close();
      await tester.pumpAndSettle();

      // Somebody can also change that while it is open.
      await tester.pumpWidget(app(disableAnimations: false));
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(grown, findsOne);
      await tester.pumpWidget(app(disableAnimations: true));
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      tester.close();
      await tester.pumpAndSettle();
      expect(inside, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  group('A dialog comes out of', () {
    final openers = <String, (Finder, Widget Function(VoidCallback open))>{
      'a button': (
        find.text('Open'),
        (open) => StyledButton(onPressed: open, child: const Text('Open')),
      ),
      'a button that somebody holds': (
        find.text('Hold'),
        (open) => StyledButton(
          onPressed: null,
          onLongPress: open,
          child: const Text('Hold'),
        ),
      ),
      'a floating button': (
        find.text('Open'),
        (open) => StyledButton.floating(
          onPressed: open,
          icon: const StyledGlyph(RawGlyph.add),
          child: const Text('Open'),
        ),
      ),
      'an icon': (
        find.byType(StyledGlyph),
        (open) => StyledIconButton(
          icon: const StyledGlyph(RawGlyph.add),
          semanticLabel: 'Add',
          onPressed: open,
        ),
      ),
      'a row of a list': (
        find.text('Milk'),
        (open) => SizedBox(
          width: 300,
          child: StyledListTile(title: const Text('Milk'), onPressed: open),
        ),
      ),
      'a row of a table': (
        find.text('Milk'),
        (open) => SizedBox(
          width: 300,
          child: StyledDataTable<String>(
            rows: const ['Eggs', 'Milk'],
            columns: [StyledDataColumn(label: 'Name', textOf: (row) => row)],
            onRowPressed: (_) => open(),
          ),
        ),
      ),
      'a chip': (
        find.text('Milk'),
        (open) => StyledChip(
          label: 'Milk',
          selected: false,
          onSelected: (_) => open(),
        ),
      ),
      'a link': (
        find.text('More'),
        (open) => StyledLink(onPressed: open, child: const Text('More')),
      ),
      'a number': (
        find.text('Tasks'),
        (open) =>
            StyledStat(labelText: 'Tasks', valueText: '12', onPressed: open),
      ),
      'a button of a group': (
        find.text('Copy'),
        (open) => StyledButtonGroup(
          items: [
            StyledButtonGroupItem(label: 'Copy', onPressed: open),
            StyledButtonGroupItem(label: 'Cut', onPressed: open),
          ],
        ),
      ),
      'a button with a menu beside it': (
        find.text('Send'),
        (open) => StyledSplitButton(
          onPressed: open,
          items: [StyledMenuItem(label: 'Later', onPressed: () {})],
          child: const Text('Send'),
        ),
      ),
      'a card of a board': (
        find.text('Milk'),
        (open) => SizedBox(
          width: 300,
          height: 200,
          child: StyledBoard<String>(
            columns: const [
              RawBoardColumn(id: 1, label: 'To do', items: ['Eggs', 'Milk']),
            ],
            labelOf: (item) => item,
            onActivate: (_) => open(),
            itemBuilder: (context, item) => Text(item),
          ),
        ),
      ),
      'an item of a tree': (
        find.text('Milk'),
        (open) => SizedBox(
          width: 300,
          child: StyledTree<String>(
            roots: const ['Food'],
            childrenOf: (item) => [
              if (item == 'Food') ...const ['Eggs', 'Milk'],
            ],
            labelOf: (item) => item,
            initiallyExpanded: const {'Food'},
            onActivate: (_) => open(),
          ),
        ),
      ),
      'a picture': (
        find.text('Hills'),
        (open) => StyledThumbnail(
          images: hills,
          index: 0,
          onPressed: open,
          child: const ColoredBox(color: yellow, child: Text('Hills')),
        ),
      ),
      'a field for files': (
        find.text('Choose'),
        (open) => SizedBox(
          width: 300,
          child: StyledFileUpload(onPressed: open, buttonLabel: 'Choose'),
        ),
      ),
      'a small button in something else': (
        find.byType(StyledGlyph).last,
        (open) => StyledChip(label: 'Milk', onDeleted: open),
      ),
    };
    for (final MapEntry(key: name, value: (content, build))
        in openers.entries) {
      testWidgets(name, (tester) async {
        tester.resize(const Size(400, 700));
        await tester.pumpWidget(
          pageWith((context) => build(() => openDialog(context, morphs: true))),
        );
        final before = await exactPicture(tester);
        final opener = tester.getRect(
          find.byType(ButtonFrame).evaluate().length == 1
              ? find.byType(ButtonFrame)
              : find
                    .ancestor(of: content, matching: find.byType(ButtonFrame))
                    .first,
        );
        name.endsWith('holds')
            ? await tester.longPress(content)
            : await tester.tap(content);
        await tester.pump();
        expect(tester.grownRect, isAt(opener));
        await tester.pumpAndSettle();
        expect(inside, findsOne);
        tester.close();
        await tester.pump();
        final closing = await tester.followBox();
        expect((closing.last.center - opener.center).distance, lessThan(4));
        expect((await exactPicture(tester)).differencesTo(before), 0);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('something that a swipe has uncovered', (tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        pageWith(
          (context) => SizedBox(
            width: 340,
            child: StyledSwipeActions(
              endActions: [
                StyledSwipeAction(
                  label: 'Delete',
                  isDestructiveAction: true,
                  onPressed: () => openDialog(context, morphs: true),
                ),
              ],
              child: const SizedBox(height: 60, child: Text('Milk')),
            ),
          ),
        ),
      );
      final before = await exactPicture(tester);
      await tester.drag(find.text('Milk'), const Offset(-150, 0));
      await tester.pumpAndSettle();
      final action = find.text('Delete'), start = tester.openerOf(action);
      await tester.tap(action);
      await tester.pump();
      expect(tester.grownRect, isAt(start));
      // A row with something dangerous only closes after a moment.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(action, findsNothing);
      final end = tester.grownRect;
      tester.close();
      await tester.pump();
      for (final box in await tester.followBox()) {
        expect((box.center - end.center).distance, lessThan(20));
      }
      expect((await exactPicture(tester)).differencesTo(before), 0);
    });
  });

  group('It does not come out of', () {
    /// A page with a card that only says that somebody has pressed it.
    Future<BuildContext> pressCard(WidgetTester tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(pageWith((_) => cardThat(() {})));
      await tester.tap(card);
      await tester.pump();
      return tester.element(card);
    }

    testWidgets('something that nobody has pressed', (tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(pageWith((_) => cardThat(() {})));
      openDialog(tester.element(card), morphs: true).ignore();
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(grown, findsNothing);
    });

    testWidgets('a card, if somebody has tapped beside it since then', (
      tester,
    ) async {
      final context = await pressCard(tester);
      await tester.tapAt(const Offset(390, 690));
      openDialog(context, morphs: true).ignore();
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(grown, findsNothing);
    });

    testWidgets('a card, if somebody has pressed a key since then', (
      tester,
    ) async {
      final context = await pressCard(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      openDialog(context, morphs: true).ignore();
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(grown, findsNothing);
    });

    testWidgets('a card, if somebody has gone back since then', (tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        StyledApp(
          debugShowCheckedModeBanner: false,
          home: Builder(
            builder: (context) => PopScope(
              canPop: false,
              // "Do you want to leave without saving?"
              onPopInvokedWithResult: (_, _) =>
                  openDialog(context, morphs: true).ignore(),
              child: Center(child: cardThat(() {})),
            ),
          ),
        ),
      );
      await tester.tap(card);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(grown, findsNothing);
    });

    testWidgets('a card, if somebody has done something else with a screen '
        'reader since then', (tester) async {
      tester.resize(const Size(400, 700));
      final semantics = tester.ensureSemantics();
      void act(SemanticsAction action, String label) =>
          tester.platformDispatcher.onSemanticsActionEvent!(
            SemanticsActionEvent(
              type: action,
              viewId: tester.view.viewId,
              nodeId: tester.heard(label).id,
            ),
          );
      for (final (action, isElse) in [
        // It can also read out something in the meantime.
        (SemanticsAction.didLoseAccessibilityFocus, false),
        (SemanticsAction.tap, true),
      ]) {
        await tester.pumpWidget(
          pageWith(
            (_) => Column(
              children: [
                cardThat(() {}),
                StyledSwitch(
                  value: false,
                  semanticLabel: 'Wi-Fi',
                  onChanged: (_) {},
                ),
              ],
            ),
          ),
        );
        act(SemanticsAction.tap, 'Card');
        await tester.pump();
        act(action, isElse ? 'Wi-Fi' : 'Card');
        await tester.pump();
        openDialog(tester.element(card), morphs: true).ignore();
        await tester.pumpAndSettle();
        expect(inside, findsOne);
        expect(grown, isElse ? findsNothing : findsOne);
        await tester.pumpWidget(const SizedBox());
      }
      semantics.dispose();
    });

    testWidgets('a card that has opened something else already', (
      tester,
    ) async {
      for (final morphs in [true, false]) {
        final context = await pressCard(tester);
        showStyledDialog<void>(
          context: context,
          morphs: morphs,
          semanticLabel: 'First',
          builder: (_) => const Text('First'),
        ).ignore();
        await tester.pumpAndSettle();
        expect(grown, morphs ? findsOne : findsNothing);
        openDialog(context, morphs: true).ignore();
        await tester.pumpAndSettle();
        expect(inside, findsOne);
        expect(grown, morphs ? findsOne : findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('something that is gone', (tester) async {
      tester.resize(const Size(400, 700));
      final isThere = ValueNotifier(true);
      addTearDown(isThere.dispose);
      late BuildContext context;
      await tester.pumpWidget(
        pageWith((page) {
          context = page;
          return ValueListenableBuilder(
            valueListenable: isThere,
            builder: (_, isThere, _) =>
                isThere ? cardThat(() {}) : const SizedBox(),
          );
        }),
      );
      await tester.tap(card);
      isThere.value = false;
      await tester.pump();
      openDialog(context, morphs: true).ignore();
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(grown, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a row beside the pages', (tester) async {
      tester.resize(const Size(400, 700));
      final pages = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        pageWith(
          alignment: Alignment.center,
          (_) => Row(
            children: [
              cardThat(
                () => openPage(pages.currentContext!, morphs: true).ignore(),
              ),
              Expanded(
                child: Navigator(
                  key: pages,
                  onGenerateRoute: (settings) => StyledPageRoute<void>(
                    settings: settings,
                    builder: (context) => Center(
                      child: StyledButton(
                        onPressed: () => openPage(context, morphs: true),
                        child: const Text('Next'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(grown, findsNothing);
      pages.currentState!.pop();
      await tester.pumpAndSettle();
      // But it does come out of something on the page.
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(inside, findsOne);
      expect(grown, findsOne);
    });
  });

  // An app can show something by itself, for example because it couldn't load a
  // page that somebody has opened.
  group('It opens as usual if somebody has gone', () {
    final ways = <String, Widget Function(Widget Function() next)>{
      'to a page of Material': (next) => Builder(
        builder: (context) => cardThat(
          () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => next()),
          ),
        ),
      ),
      'to another tab': (next) => Keeper(
        0,
        builder: (tab, onChanged) => IndexedStack(
          index: tab,
          children: [cardThat(() => onChanged(1)), next()],
        ),
      ),
    };
    for (final MapEntry(key: where, value: build) in ways.entries) {
      for (final MapEntry(key: name, value: open) in growing.entries) {
        testWidgets('$where: ${name.toLowerCase()}', (tester) async {
          tester.resize(const Size(300, 400));
          await tester.pumpWidget(
            pageWith(
              (_) => build(
                () => const ColoredBox(color: paper, child: Text('Next')),
              ),
            ),
          );
          await tester.tap(card);
          await tester.pumpAndSettle();
          expect(card, findsNothing);

          Future<List<Pixels>> film({required bool morphs}) async {
            final film = <Pixels>[];
            Future<void> look() async => film.add(await exactPicture(tester));
            final context = tester.element(find.text('Next'));
            open(context, morphs: morphs).ignore();
            await tester.everyFrame(look);
            expect(inside, findsOne);
            tester.close();
            await tester.everyFrame(look);
            expect(inside, findsNothing);
            return film;
          }

          final now = await film(morphs: true);
          final usual = await film(morphs: false);
          expect(now, hasLength(usual.length));
          for (final (index, frame) in now.indexed) {
            expect(frame.differencesTo(usual[index]), 0, reason: '$index');
          }
        });
      }
    }
  });

  testWidgets('If it has opened as usual, it still moves to another look', (
    tester,
  ) async {
    tester.resize(const Size(300, 400));
    final color = ValueNotifier(yellow), tab = ValueNotifier(0);
    addTearDown(color.dispose);
    addTearDown(tab.dispose);
    late BuildContext page;
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: Listenable.merge([color, tab]),
        builder: (context, _) => pageWith(
          theme: StyledThemeData(popups: Style(color: color.value)),
          (context) {
            page = context;
            return IndexedStack(
              index: tab.value,
              children: [cardThat(() => tab.value = 1), const Text('Next')],
            );
          },
        ),
      ),
    );
    await tester.tap(card);
    await tester.pumpAndSettle();
    openDialog(page, morphs: true).ignore();
    await tester.pumpAndSettle();
    final colors = <Color>[];
    Future<void> look() async => colors.add(
      (await exactPicture(tester))
          .at(tester.getTopLeft(inside) - const Offset(4, 4)),
    );
    await look();
    expect(colors.single, yellow);
    color.value = green;
    await tester.everyFrame(look);
    expect(colors.toSet().length, greaterThan(8));
    expect(colors.last, green);
  });

  group('A screen reader finds what is in it where it is:', () {
    for (final MapEntry(key: name, value: open) in growing.entries) {
      testWidgets(name.toLowerCase(), (tester) async {
        final semantics = tester.ensureSemantics();
        tester.resize(const Size(400, 700));
        Future<Rect> heard({required bool morphs}) async {
          await tester.pumpWidget(
            pageWith(
              (context) => cardThat(() => open(context, morphs: morphs)),
            ),
          );
          await tester.tap(card);
          await tester.pumpAndSettle();
          SemanticsNode? node = tester.getSemantics(inside);
          var place = node.rect;
          for (; node != null; node = node.parent) {
            if (node.transform case final transform?) {
              place = MatrixUtils.transformRect(transform, place);
            }
          }
          tester.close();
          await tester.pumpAndSettle();
          return place;
        }

        final usual = await heard(morphs: false);
        expect(await heard(morphs: true), isAt(usual));
        semantics.dispose();
      });
    }
  });

  testWidgets('An app can also load something first', (tester) async {
    tester.resize(const Size(400, 700));
    await tester.pumpWidget(
      pageWith(
        (context) => cardThat(() async {
          await Future<void>.delayed(const Duration(seconds: 2));
          if (context.mounted) openDialog(context, morphs: true).ignore();
        }),
      ),
    );
    final start = tester.openerOf(card);
    await tester.tap(card);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(tester.grownRect, isAt(start));
    await tester.pumpAndSettle();
    expect(inside, findsOne);
  });

  group('With the keyboard', () {
    testWidgets('it does the same, and the focus goes back', (tester) async {
      tester.resize(const Size(400, 700));
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        pageWith(
          (context) => cardThat(
            () => openDialog(context, morphs: true),
            focusNode: focus,
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      final before = await exactPicture(tester);
      final start = tester.openerOf(card);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(tester.grownRect, isAt(start));
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(inside, findsNothing);
      expect(focus.hasFocus, isTrue);
      expect((await exactPicture(tester)).differencesTo(before), 0);
    });

    testWidgets('a screen reader does the same', (tester) async {
      tester.resize(const Size(400, 700));
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        pageWith(
          (context) => cardThat(() => openDialog(context, morphs: true)),
        ),
      );
      final start = tester.openerOf(card);
      tester.semantics.tap(find.semantics.byLabel('Card'));
      await tester.pump();
      expect(tester.grownRect, isAt(start));
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Inside'), findsOne);
      expect(find.semantics.byLabel('Card'), findsNothing);
      tester.close();
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Card'), findsOne);
      handle.dispose();
    });
  });

  group('Without anything to go back to,', () {
    /// Everything that can happen to a card while something is open.
    final losses =
        <String, Widget Function(Widget card, {required bool isLost})>{
          'because the card is gone': (card, {required isLost}) =>
              isLost ? const SizedBox(width: 150, height: 100) : card,
          'because the card is hidden': (card, {required isLost}) =>
              Offstage(offstage: isLost, child: card),
          'because there is another tab': (card, {required isLost}) =>
              IndexedStack(
                index: isLost ? 1 : 0,
                children: [card, const SizedBox(width: 150, height: 100)],
              ),
          'because a page covers it': (card, {required isLost}) => SizedBox(
            width: 200,
            height: 200,
            child: Navigator(
              pages: [
                StyledPage<void>(child: Center(child: card)),
                if (isLost) const StyledPage<void>(child: SizedBox()),
              ],
              onDidRemovePage: (_) {},
            ),
          ),
          'because it is scrolled away': (card, {required isLost}) => SizedBox(
            width: 200,
            height: 200,
            child: ClipRect(
              child: Transform.translate(
                offset: isLost ? const Offset(0, -260) : Offset.zero,
                child: card,
              ),
            ),
          ),
        };
    for (final MapEntry(key: reason, value: build) in losses.entries) {
      for (final MapEntry(key: name, value: open) in growing.entries) {
        // Nothing moves below a page, so what covers the card would only come
        // when that closes.
        if (name == 'A page' && reason.endsWith('covers it')) continue;
        testWidgets('${name.toLowerCase()} closes as usual $reason', (
          tester,
        ) async {
          tester.resize(const Size(400, 700));
          final isLost = ValueNotifier(false);
          addTearDown(isLost.dispose);
          late BuildContext context;
          await tester.pumpWidget(
            pageWith((page) {
              context = page;
              return ValueListenableBuilder(
                valueListenable: isLost,
                builder: (_, lost, _) => build(
                  cardThat(() => open(context, morphs: true)),
                  isLost: lost,
                ),
              );
            }),
          );
          await tester.tap(card);
          await tester.pumpAndSettle();
          final end = tester.grownRect;
          isLost.value = true;
          await tester.pumpAndSettle();
          tester.close();
          await tester.pump();
          // It doesn't get smaller, except for a little scale.
          for (final box in await tester.followBox()) {
            expect(box.width, greaterThan(end.width * 0.9));
            expect(box.height, greaterThan(end.height * 0.9));
          }
          expect(inside, findsNothing);
          expect(tester.takeException(), isNull);

          // The next time, all is well again.
          isLost.value = false;
          await tester.pumpAndSettle();
          final start = tester.openerOf(card);
          await tester.tap(card);
          await tester.pump();
          expect(tester.grownRect, isAt(start));
          await tester.pumpAndSettle();
          tester.close();
          await tester.pump();
          final closing = await tester.followBox();
          expect((closing.last.center - start.center).distance, lessThan(4));
        });
      }
    }

    testWidgets('it still goes to where that was if it was on its way', (
      tester,
    ) async {
      tester.resize(const Size(400, 700));
      for (final MapEntry(value: open) in growing.entries) {
        final isThere = ValueNotifier(true);
        addTearDown(isThere.dispose);
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: pageWith(
              (context) => ValueListenableBuilder(
                valueListenable: isThere,
                builder: (_, isThere, _) => isThere
                    ? cardThat(() => open(context, morphs: true))
                    : const SizedBox(width: 150, height: 100),
              ),
            ),
          ),
        );
        final start = tester.openerOf(card);
        await tester.tap(card);
        await tester.pumpAndSettle();
        final end = tester.grownRect;
        tester.close();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 32));
        await tester.pump(const Duration(milliseconds: 32));
        final then = tester.grownRect;
        expect(then, isNot(isAt(end)));
        isThere.value = false;
        final rest = await tester.followBox();
        expect(
          (rest.last.center - start.center).distance,
          lessThan((then.center - start.center).distance / 4 + 4),
        );
        expect(inside, findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('What an item of a menu opens', () {
    Widget menu({bool morphs = false, required void Function() onPressed}) =>
        StyledMenuButton(
          morphs: morphs,
          items: [
            StyledMenuItem(label: 'Copy', onPressed: () {}),
            StyledMenuItem(label: 'Rename', onPressed: onPressed),
          ],
          child: const Text('More'),
        );
    final more = find.text('More'), item = find.text('Rename');

    for (final morphs in [false, true]) {
      testWidgets('comes out of it, and goes back to the button of the menu'
          '${morphs ? ', which turns into that' : ''}', (tester) async {
        tester.resize(const Size(400, 700));
        await tester.pumpWidget(
          pageWith(
            (context) => menu(
              morphs: morphs,
              onPressed: () => openDialog(context, morphs: true),
            ),
          ),
        );
        final before = await exactPicture(tester);
        final button = tester.openerOf(more);
        for (var i = 0; i < 2; i++) {
          await tester.tap(more);
          await tester.pumpAndSettle();
          final start = tester.openerOf(item);
          await tester.tap(item);
          await tester.pump();
          expect(tester.newRect, isAt(start));
          await tester.pumpAndSettle();
          expect(item, findsNothing);
          expect(grown, findsOne);
          final end = tester.grownRect;

          tester.close();
          await tester.pump();
          expectWay([...await tester.followBox(), button], end, button);
          expect((await exactPicture(tester)).differencesTo(before), 0);
        }
      });
    }

    for (final MapEntry(key: name, value: open) in growing.entries) {
      testWidgets('covers the page while the menu closes: '
          '${name.toLowerCase()}', (tester) async {
        tester.resize(const Size(400, 700));
        const white = Style(color: Color(0xFFFFFFFF), side: BorderSide.none);
        await tester.pumpWidget(
          pageWith(
            theme: const StyledThemeData(page: white, popups: white),
            (context) => ColoredBox(
              color: green,
              child: Align(
                alignment: const Alignment(-0.6, -0.5),
                child: menu(onPressed: () => open(context, morphs: true)),
              ),
            ),
          ),
        );

        /// How white the box is, by how open it is.
        final seen = <(double, double)>[];
        Future<void> look() async {
          if (!tester.any(inside)) return;
          final place = tester.newRect.centerRight - const Offset(3, 0);
          final open = tester.widget<GrowingPopup>(grown.last).open.value;
          seen.add((open, (await exactPicture(tester)).at(place).r));
        }

        await tester.tap(more);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pump();
        await tester.everyFrame(look);
        expect(seen.length, greaterThan(10));
        for (final (open, white) in seen) {
          if (open > 0.25) expect(white, greaterThan(0.97), reason: '$seen');
        }
      });

      testWidgets('can go back at any time: ${name.toLowerCase()}', (
        tester,
      ) async {
        tester.resize(const Size(400, 700));
        for (final time in [48, 96, 160]) {
          await tester.pumpWidget(
            pageWith(
              (context) => menu(onPressed: () => open(context, morphs: true)),
            ),
          );
          await tester.tap(more);
          await tester.pumpAndSettle();
          await tester.tap(item);
          await tester.pump();
          final film = [await exactPicture(tester)];
          for (var t = 0; t < time; t += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            film.add(await exactPicture(tester));
          }
          tester.close();
          await tester.everyFrame(
            () async => film.add(await exactPicture(tester)),
          );
          expectNoJumps(film);
          expect(inside, findsNothing);
        }
      });
    }

    testWidgets('comes out of the button if the menu has gone by then', (
      tester,
    ) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        pageWith(
          (context) => menu(
            onPressed: () async {
              await Future<void>.delayed(const Duration(seconds: 2));
              if (context.mounted) openDialog(context, morphs: true).ignore();
            },
          ),
        ),
      );
      final button = tester.openerOf(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
      expect(item, findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(tester.grownRect, isAt(button));
      await tester.pumpAndSettle();
      expect(inside, findsOne);
    });

    testWidgets('comes out of it, also in a menu for a right click', (
      tester,
    ) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        pageWith(
          (context) => StyledContextMenu(
            items: [
              StyledMenuItem(
                label: 'Rename',
                onPressed: () => openDialog(context, morphs: true),
              ),
            ],
            child: const SizedBox(width: 200, height: 100, child: Text('Note')),
          ),
        ),
      );
      final before = await exactPicture(tester);
      await tester.longPress(find.text('Note'));
      await tester.pumpAndSettle();
      final start = tester.openerOf(item);
      await tester.tap(item);
      await tester.pump();
      expect(tester.grownRect, isAt(start));
      await tester.pumpAndSettle();
      final end = tester.grownRect;
      tester.close();
      await tester.pump();
      for (final box in await tester.followBox()) {
        expect(box.width, greaterThan(end.width * 0.9));
      }
      expect((await exactPicture(tester)).differencesTo(before), 0);
    });

    testWidgets('comes out of it, also in a bar with menus', (tester) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        pageWith(
          (context) => StyledMenuBar(
            menus: [
              StyledMenu(
                label: 'File',
                items: [
                  StyledMenuItem(
                    label: 'Rename',
                    onPressed: () => openDialog(context, morphs: true),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      final start = tester.openerOf(item);
      await tester.tap(item);
      await tester.pump();
      expect(tester.grownRect, isAt(start));
      await tester.pumpAndSettle();
      expect(inside, findsOne);
    });
  });

  group(
    'Something that comes after something else goes back to the start,',
    () {
      testWidgets('after a dialog', (tester) async {
        tester.resize(const Size(400, 700));
        await tester.pumpWidget(
          pageWith(
            (page) => cardThat(
              () => showStyledDialog<void>(
                context: page,
                morphs: true,
                semanticLabel: 'First',
                builder: (context) => StyledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    openDialog(page, morphs: true).ignore();
                  },
                  child: const Text('Next'),
                ),
              ),
            ),
          ),
        );
        final before = await exactPicture(tester);
        final start = tester.openerOf(card), next = find.text('Next');
        await tester.tap(card);
        await tester.pumpAndSettle();
        final button = tester.openerOf(next);
        await tester.tap(next);
        await tester.pump();
        expect(tester.newRect, isAt(button));
        await tester.pumpAndSettle();
        expect(next, findsNothing);
        final end = tester.grownRect;
        tester.close();
        await tester.pump();
        expectWay([...await tester.followBox(), start], end, start);
        expect((await exactPicture(tester)).differencesTo(before), 0);
      });

      testWidgets('after an action sheet', (tester) async {
        tester.resize(const Size(400, 700));
        await tester.pumpWidget(
          pageWith(
            (context) => cardThat(() async {
              final choice = await showStyledActionSheet<int>(
                context: context,
                morphs: true,
                actions: const [StyledAlertAction(label: 'Delete', value: 1)],
              );
              if (choice == 1 && context.mounted) {
                openDialog(context, morphs: true).ignore();
              }
            }),
          ),
        );
        final start = tester.openerOf(card), action = find.text('Delete');
        await tester.tap(card);
        await tester.pumpAndSettle();
        final row = tester.openerOf(action);
        await tester.tap(action);
        await tester.pump();
        expect(tester.newRect, isAt(row));
        await tester.pumpAndSettle();
        final end = tester.grownRect;
        tester.close();
        await tester.pump();
        expectWay([...await tester.followBox(), start], end, start);
      });

      testWidgets('after a command', (tester) async {
        tester.resize(const Size(400, 700));
        await tester.pumpWidget(
          pageWith(
            (context) => cardThat(
              () => showStyledCommandPalette(
                context: context,
                morphs: true,
                commands: [
                  StyledCommand(
                    label: 'Rename',
                    onPressed: () => openDialog(context, morphs: true),
                  ),
                ],
              ),
            ),
          ),
        );
        final start = tester.openerOf(card), command = find.text('Rename');
        await tester.tap(card);
        await tester.pumpAndSettle();
        final row = tester.openerOf(command);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(tester.newRect, isAt(row));
        await tester.pumpAndSettle();
        final end = tester.grownRect;
        tester.close();
        await tester.pump();
        expectWay([...await tester.followBox(), start], end, start);
      });
    },
  );

  for (final (name, time) in [('short', 40), ('long', 600)]) {
    testWidgets('A $name press on a card does not make the page red', (
      tester,
    ) async {
      tester.resize(const Size(400, 700));
      await tester.pumpWidget(
        pageWith(
          (context) => StyledCard(
            onPressed: () => openPage(context, morphs: true),
            style: const Style(
              width: 150,
              height: 100,
              color: Color(0xFFFFFFFF),
              pressed: Style(color: Color(0xFFFF0000)),
            ),
            child: const Text('Card'),
          ),
        ),
      );
      final start = tester.openerOf(card);
      final finger = await tester.startGesture(start.center);
      for (var t = 0; t < time; t += 20) {
        await tester.pump(const Duration(milliseconds: 20));
      }
      await finger.up();
      final reds = <double>[];
      await tester.everyFrame(() async {
        final box = tester.any(grown) ? tester.grownRect : start;
        final place = box.bottomCenter - const Offset(0, 8);
        reds.add(1 - (await exactPicture(tester)).at(place).g);
      });
      // The color goes away, instead of going through all of it.
      for (var i = 1; i < reds.length; i++) {
        expect(reds[i], lessThan(reds[i - 1] + 0.05), reason: '$i of $reds');
      }
      expect(reds[5], lessThan(0.05), reason: '$reds');
    });
  }

  testWidgets('A page goes back to its card, also in another column', (
    tester,
  ) async {
    tester.resize(const Size(400, 700));
    final done = ValueNotifier(false);
    addTearDown(done.dispose);
    await tester.pumpWidget(
      pageWith(
        alignment: Alignment.topLeft,
        (context) => ValueListenableBuilder(
          valueListenable: done,
          builder: (context, isDone, _) => StyledBoard<String>(
            columns: [
              RawBoardColumn(
                id: 1,
                label: 'To do',
                items: ['Eggs', if (!isDone) 'Milk'],
              ),
              RawBoardColumn(
                id: 2,
                label: 'Done',
                items: ['Bread', if (isDone) 'Milk'],
              ),
            ],
            columnWidth: 180,
            labelOf: (item) => item,
            onActivate: (_) => openPage(context, morphs: true),
            itemBuilder: (context, item) => Text(item),
          ),
        ),
      ),
    );
    final milk = find.text('Milk'), start = tester.openerOf(milk);
    await tester.tap(milk);
    await tester.pump();
    expect(tester.grownRect, isAt(start));
    await tester.pumpAndSettle();
    done.value = true;
    await tester.pumpAndSettle();
    final end = tester.grownRect;
    tester.close();
    await tester.pump();
    final closing = await tester.followBox(), place = tester.openerOf(milk);
    expect(place.left, greaterThan(start.right));
    expectWay([...closing, place], end, place);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Two of the same card do not get in each other\'s way', (
    tester,
  ) async {
    tester.resize(const Size(400, 700));
    await tester.pumpWidget(
      pageWith((context) => cardThat(() => openDialog(context, morphs: true))),
    );
    final before = await exactPicture(tester);
    final start = tester.openerOf(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    tester.close();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // Somebody wants it again while it still closes.
    await tester.tapAt(start.center);
    await tester.pump();
    expect(grown, findsExactly(2));
    await tester.pumpAndSettle();
    expect(grown, findsOne);
    tester.close();
    await tester.pumpAndSettle();
    expect((await exactPicture(tester)).differencesTo(before), 0);
    expect(tester.takeException(), isNull);
  });
}
