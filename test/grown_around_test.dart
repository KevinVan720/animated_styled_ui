// What is around a button that something has grown out of: a hint that follows a
// part of it, pages behind it, or a page of Material that is still on its way.

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, MaterialPageRoute, Scaffold, Slider;
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

import 'support/app.dart';
import 'support/grown.dart';
import 'support/pixels.dart';
import 'support/seen.dart';

void main() {
  const window = Size(400, 700);
  final hint = find.text('New!');

  group('A hint beside something', () {
    /// Everything on the card that can have a hint. It can have a layer of its
    /// own, which nobody draws again when the card is back.
    Widget content({required bool isApart}) {
      const icon = _Hint(child: SizedBox.square(dimension: 20));
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          const Text('Card'),
          isApart ? const RepaintBoundary(child: icon) : icon,
        ],
      );
    }

    final openers = <String, Widget Function(Widget content)>{
      for (final MapEntry(key: name, value: open) in growing.entries)
        'a card that opens ${name.toLowerCase()}': (content) => Builder(
          builder: (context) => StyledCard(
            onPressed: () => open(context, morphs: true),
            child: content,
          ),
        ),
      'the button of a menu': (content) => StyledMenuButton(
        morphs: true,
        items: [StyledMenuItem(label: 'Inside', onPressed: () {})],
        child: content,
      ),
    };
    for (final MapEntry(key: name, value: build) in openers.entries) {
      for (final isApart in [false, true]) {
        testWidgets('in $name stays there${isApart ? ', also apart' : ''}', (
          tester,
        ) async {
          tester.resize(window);
          final top = ValueNotifier(100.0);
          addTearDown(top.dispose);
          await tester.pumpWidget(
            pageWith(
              alignment: Alignment.topLeft,
              (_) => ValueListenableBuilder(
                valueListenable: top,
                builder: (_, top, child) => Padding(
                  padding: EdgeInsets.fromLTRB(60, top, 0, 0),
                  child: child,
                ),
                child: build(content(isApart: isApart)),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final place = tester.getTopLeft(hint);
          expect(place.dy, greaterThan(100));

          void look() {
            expect(tester.takeException(), isNull);
            if (tester.any(hint)) {
              expect((tester.getTopLeft(hint) - place).distance, lessThan(0.5));
            }
          }

          for (var i = 0; i < 2; i++) {
            await tester.tap(card);
            await tester.everyFrame(look);
            expect(inside, findsOne);
            name.endsWith('menu')
                ? await tester.tapAt(const Offset(1, 1))
                : tester.close();
            await tester.everyFrame(look);
            expect(inside, findsNothing);
          }
          // And it still goes along with that.
          top.value = 140;
          await tester.pump();
          expect(tester.getTopLeft(hint) - place, const Offset(0, 40));
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('can also be a part of that', (tester) async {
      tester.resize(window);
      final link = LayerLink();
      await tester.pumpWidget(
        pageWith(
          (context) => StyledCard(
            onPressed: () => growing['A dialog']!(context, morphs: true),
            child: Stack(
              children: [
                CompositedTransformTarget(
                  link: link,
                  child: const Text('Card'),
                ),
                CompositedTransformFollower(
                  link: link,
                  offset: const Offset(20, 0),
                  child: const ColoredBox(color: green, child: Text('New!')),
                ),
              ],
            ),
          ),
        ),
      );
      final place = tester.getTopLeft(hint);
      expect(place, tester.getTopLeft(card) + const Offset(20, 0));
      void look() => expect(tester.takeException(), isNull);
      await tester.tap(card);
      await tester.everyFrame(look);
      expect(inside, findsOne);
      tester.close();
      await tester.everyFrame(look);
      expect(tester.getTopLeft(hint), place);
    });

    testWidgets('does not come up if nobody can see that', (tester) async {
      tester.resize(window);
      await tester.pumpWidget(
        pageWith(
          (context) => StyledCard(
            onPressed: () => growing['A dialog']!(context, morphs: true),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Card'),
                // The hint would be below the dialog.
                Offstage(child: _Hint(child: SizedBox(width: 20, height: 400))),
              ],
            ),
          ),
        ),
      );
      // The dialog makes the page darker.
      bool isGreen(Color color) =>
          color.g > color.r + 0.1 && color.g > color.b + 0.1;
      expect(isGreen(green), true);
      Future<void> look() async =>
          expect((await exactPicture(tester)).placeOf(isGreen), isNull);
      await look();
      await tester.tap(card);
      await tester.everyFrame(look);
      expect(inside, findsOne);
      tester.close();
      await tester.everyFrame(look);
    });

    testWidgets('can also be the value of a slider', (tester) async {
      tester.resize(window);
      for (final (:slider, :value) in [
        (
          slider: Slider(value: 4, max: 10, divisions: 10, onChanged: (_) {}),
          value: null,
        ),
        (
          slider: RawSlider(
            value: 0.4,
            onChanged: (_) {},
            showValueIndicator: RawSliderValueIndicator.always,
            valueIndicatorBuilder: (_, _) => const Text('40 %'),
            trackBuilder: (_, _) => const ColoredBox(color: blue),
          ),
          value: find.text('40 %'),
        ),
      ]) {
        for (final name in ['A dialog', 'A page']) {
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: Scaffold(
                body: Center(
                  child: Builder(
                    builder: (context) => StyledCard(
                      onPressed: () => growing[name]!(context, morphs: true),
                      style: const Style(width: 300),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [const Text('Card'), slider],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final place = switch (value) {
            final value? => tester.getTopLeft(value),
            null => null,
          };
          void look() {
            expect(tester.takeException(), isNull);
            if (value != null && tester.any(value)) {
              expect(tester.getTopLeft(value), place);
            }
          }

          await tester.tap(card);
          await tester.everyFrame(look);
          expect(inside, findsOne);
          tester.close();
          await tester.everyFrame(look);
          expect(inside, findsNothing);
        }
      }
    });
  });

  /// Such as the bubble of a chat, or a small player.
  group('A card in front of all pages', () {
    const place = Rect.fromLTWH(200, 500, 150, 100);

    Future<void> pressCard(
      WidgetTester tester,
      void Function(BuildContext context) open,
    ) async {
      tester.resize(window);
      late BuildContext page;
      await tester.pumpWidget(
        pageWith((context) {
          page = context;
          return const Text('First page');
        }),
      );
      final entry = OverlayEntry(
        builder: (_) =>
            Positioned.fromRect(rect: place, child: cardThat(() => open(page))),
      );
      addTearDown(() {
        entry
          ..remove()
          ..dispose();
      });
      Overlay.of(page).insert(entry);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(inside, findsOne);
    }

    testWidgets('is not there while its page is', (tester) async {
      final semantics = tester.ensureSemantics();
      final log = <String>[];
      await pressCard(tester, (context) {
        log.add('open');
        Navigator.push<void>(
          context,
          StyledPageRoute(
            morphs: true,
            builder: (_) => Stack(
              children: [
                const Text('Inside'),
                Positioned.fromRect(
                  rect: place,
                  child: StyledButton(
                    onPressed: () => log.add('send'),
                    child: const Text('Send'),
                  ),
                ),
              ],
            ),
          ),
        );
      });
      expect(find.semantics.byLabel('Card'), findsNothing);
      // Somebody presses what they see.
      await tester.tapAt(place.center);
      await tester.pumpAndSettle();
      expect(log, ['open', 'send']);

      tester.close();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.semantics.byLabel('Card'), findsOne);
      await tester.pumpAndSettle();
      await tester.tapAt(place.center);
      expect(log, ['open', 'send', 'open']);
      semantics.dispose();
    });

    testWidgets('is not there while its dialog is', (tester) async {
      var opened = 0;
      await pressCard(tester, (context) {
        opened++;
        growing['A dialog']!(context, morphs: true);
      });
      // There is nothing but the barrier, so this closes it.
      await tester.tapAt(place.center);
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(inside, findsNothing);
    });

    testWidgets('is still there if nothing has grown out of it', (
      tester,
    ) async {
      var opened = 0;
      await pressCard(tester, (context) {
        opened++;
        growing['A page']!(context, morphs: false);
      });
      await tester.tapAt(place.center);
      expect(opened, 2);
      await tester.pumpAndSettle();
    });
  });

  // On Android, there is only a picture of such a page until it has come. In a
  // browser, it is the page itself, so things can grow out of it.
  group('While a page of Material still comes,', () {
    Future<void> open(
      WidgetTester tester, {
      required int milliseconds,
      required WidgetBuilder builder,
    }) async {
      tester.resize(const Size(300, 500));
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        pictured(
          MaterialApp(
            navigatorKey: navigator,
            debugShowCheckedModeBanner: false,
            home: const ColoredBox(color: paper, child: SizedBox.expand()),
          ),
        ),
      );
      navigator.currentState!
          .push(
            MaterialPageRoute<void>(
              builder: (_) => ColoredBox(
                color: paper,
                child: Align(
                  alignment: const Alignment(-0.6, -0.8),
                  child: Builder(builder: builder),
                ),
              ),
            ),
          )
          .ignore();
      await tester.pump();
      for (var i = 0; i < milliseconds; i += 16) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    for (final milliseconds in [80, 190]) {
      testWidgets(
        'a dialog opens as usual after $milliseconds ms, and goes back '
        'into the card',
        (tester) async {
          Future<List<Pixels>> film({required bool morphs}) async {
            await open(
              tester,
              milliseconds: milliseconds,
              builder: (context) => cardThat(
                () => showStyledDialog<void>(
                  context: context,
                  morphs: morphs,
                  builder: (_) => const Text('Inside'),
                ),
              ),
            );
            await tester.tap(card);
            await tester.pump();
            final film = <Pixels>[];
            await tester.everyFrame(
              () async => film.add(await exactPicture(tester)),
            );
            expect(inside, findsOne);
            return film;
          }

          final usual = await film(morphs: false);
          await tester.pumpWidget(const SizedBox());
          final now = await film(morphs: true);
          if (!kIsWeb) {
            expect(now, hasLength(usual.length));
            for (final (index, frame) in now.indexed) {
              expect(frame.differencesTo(usual[index]), 0, reason: '$index');
            }
          }

          final start = tester.grownRect;
          tester.close();
          expectWay(await tester.followBox(), start, tester.openerOf(card));
        },
      );
    }

    testWidgets('a menu opens as usual, and grows the next time', (
      tester,
    ) async {
      await open(
        tester,
        milliseconds: 80,
        builder: (_) => StyledMenuButton(
          morphs: true,
          items: [StyledMenuItem(label: 'Inside', onPressed: () {})],
          child: const Text('Card'),
        ),
      );
      for (final grows in [kIsWeb, true, true]) {
        await tester.tap(card);
        await tester.pump();
        final heights = <double>[];
        await tester.everyFrame(() => heights.add(tester.grownRect.height));
        expect(inside, findsOne);
        final end = heights.last;
        expect(heights[3], grows ? lessThan(end - 1) : end);
        await tester.tapAt(const Offset(290, 490));
        await tester.pumpAndSettle();
        expect(inside, findsNothing);
      }
    });
  });
}

/// A small hint below something, as Flutter shows how to make one. Many packages
/// for tooltips work like that.
class _Hint extends StatefulWidget {
  const _Hint({required this.child});

  final Widget child;

  @override
  State<_Hint> createState() => _HintState();
}

class _HintState extends State<_Hint> {
  final _link = LayerLink(), _hint = OverlayPortalController()..show();

  @override
  Widget build(BuildContext context) => CompositedTransformTarget(
    link: _link,
    child: OverlayPortal(
      controller: _hint,
      overlayChildBuilder: (context) => Positioned(
        left: 0,
        top: 0,
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomCenter,
          child: const ColoredBox(color: green, child: Text('New!')),
        ),
      ),
      child: widget.child,
    ),
  );
}
