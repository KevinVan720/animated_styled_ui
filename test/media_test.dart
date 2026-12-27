import 'dart:async';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/drawn.dart';
import 'support/film.dart';

void main() {
  final media = find.byType(StyledMedia);
  final icon = find.byType(StyledGlyph);

  Widget inBox(Widget child) => filmed(
    app(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 200, child: child),
          const Text('below'),
        ],
      ),
    ),
  );

  double place(WidgetTester tester) => tester.getTopLeft(find.text('below')).dy;

  /// The color in the middle of the picture, above the hill in it.
  Future<Color> colorOf(WidgetTester tester) =>
      colorAt(tester, tester.getRect(media).topCenter + const Offset(0, 20));

  /// Something changes smoothly, without moving what is below the picture.
  Future<void> expectToStay(
    WidgetTester tester,
    Future<void> Function() action,
  ) async {
    final places = {place(tester)};
    expectSmooth(
      await film(tester, action, onFrame: (_) => places.add(place(tester))),
      'the picture',
    );
    expect(places, hasLength(1));
    await tester.pumpAndSettle();
  }

  testWidgets('It has its size before the picture is there', (tester) async {
    tester.resize(const Size(300, 300));
    final isLoaded = Completer<void>();
    await tester.pumpWidget(
      inBox(StyledMedia(image: Drawn(isLoaded: isLoaded.future))),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(media), const Size(200, 200 * 9 / 16));
    expect(icon, findsNothing);
    final placeholder = await colorOf(tester);
    await expectToStay(tester, () async => isLoaded.complete());
    expect(await colorOf(tester), blue);
    expect(placeholder, isNot(blue));
  });

  testWidgets('A picture that is there already is shown at once', (
    tester,
  ) async {
    tester.resize(const Size(300, 300));
    await tester.pumpWidget(inBox(StyledMedia(image: Drawn())));
    expect(await colorOf(tester), blue);
  });

  testWidgets('There is an icon if it can not be loaded', (tester) async {
    tester.resize(const Size(300, 300));
    final isLoaded = Completer<void>();
    await tester.pumpWidget(
      inBox(StyledMedia(image: Drawn(isLoaded: isLoaded.future))),
    );
    await tester.pumpAndSettle();
    await expectToStay(
      tester,
      () async => isLoaded.completeError(Exception('No connection')),
    );
    expect(tester.takeException(), isNull);
    expect(icon, findsOne);
    expect(tester.getCenter(icon), tester.getCenter(media));
    // Then somebody has found another one.
    await expectToStay(
      tester,
      () => tester.pumpWidget(inBox(StyledMedia(image: Drawn()))),
    );
    expect(icon, findsNothing);
    expect(await colorOf(tester), blue);
    // Or there is none at all.
    await expectToStay(
      tester,
      () => tester.pumpWidget(inBox(const StyledMedia(image: null))),
    );
    expect(icon, findsOne);
  });

  testWidgets('The icon has the color of the texts', (tester) async {
    await tester.pumpWidget(
      app(
        const SizedBox(
          width: 200,
          child: StyledMedia(
            image: null,
            style: Style(textStyle: TextStyle(color: red)),
          ),
        ),
      ),
    );
    expect(IconTheme.of(tester.element(icon)).color, red);
  });

  testWidgets('Another picture takes the place of the last one', (
    tester,
  ) async {
    tester.resize(const Size(300, 300));
    await tester.pumpWidget(inBox(StyledMedia(image: Drawn())));
    final isLoaded = Completer<void>();
    await tester.pumpWidget(
      inBox(
        StyledMedia(
          image: Drawn(color: red, isLoaded: isLoaded.future),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The old one is there until the new one has come.
    expect(await colorOf(tester), blue);
    await expectToStay(tester, () async => isLoaded.complete());
    expect(await colorOf(tester), red);
    expect(find.byType(Image), findsOne);
  });

  testWidgets('Pictures that nobody has seen are forgotten', (tester) async {
    tester.resize(const Size(300, 300));
    await tester.pumpWidget(inBox(StyledMedia(image: Drawn())));
    final late = [Completer<void>(), Completer<void>()];
    for (final (index, isLoaded) in late.indexed) {
      await tester.pumpWidget(
        inBox(
          StyledMedia(
            image: Drawn(
              color: index == 0 ? red : yellow,
              isLoaded: isLoaded.future,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }
    late.first.complete();
    await tester.pumpAndSettle();
    expect(await colorOf(tester), blue);
    late.last.complete();
    await tester.pumpAndSettle();
    expect(await colorOf(tester), yellow);
    expect(find.byType(Image), findsOne);
  });

  testWidgets('It can go away before the picture is there', (tester) async {
    final isLoaded = Completer<void>();
    await tester.pumpWidget(
      inBox(StyledMedia(image: Drawn(isLoaded: isLoaded.future))),
    );
    await tester.pumpWidget(app(const SizedBox()));
    isLoaded.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Its form and its caption change smoothly', (tester) async {
    Widget page(double ratio, String? caption) => inBox(
      StyledMedia(
        image: Drawn(),
        aspectRatio: ratio,
        caption: caption == null ? null : Text(caption),
      ),
    );
    tester.resize(const Size(300, 400));
    await tester.pumpWidget(page(2, null));
    for (final (ratio, caption) in [
      (1.0, null),
      (1.0, 'On our last day'),
      (2.0, 'On our last day'),
      (2.0, null),
    ]) {
      final start = place(tester);
      final places = [start];
      await tester.pumpWidget(page(ratio, caption));
      for (var i = 0; i < 40; i++) {
        places.add(place(tester));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final end = places.last;
      expect(end, isNot(start));
      for (var i = 1; i < places.length; i++) {
        final step = (places[i] - places[i - 1]) / (end - start);
        expect(step, inInclusiveRange(-0.001, 0.4), reason: '$places');
      }
      await tester.pumpAndSettle();
      // The picture is always as wide as before.
      expect(tester.lookIn(media).width, double.infinity);
      expect(tester.getSize(find.byType(Image)), Size(200, 200 / ratio));
    }
  });

  testWidgets('It fits into a height', (tester) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 200,
          height: 90,
          child: StyledMedia(image: Drawn(), caption: const Text('A hill')),
        ),
      ),
    );
    final all = tester.getRect(media), caption = find.text('A hill');
    final picture = tester.getRect(find.byType(Image));
    expect(all.size, const Size(200, 90));
    expect(picture.topLeft, all.topLeft);
    expect(tester.getRect(caption).bottom, all.bottom);
    expect(tester.getRect(caption).top - picture.bottom, 8);
  });

  testWidgets('It can be small, and at the end', (tester) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        app(
          direction: direction,
          SizedBox(
            width: 200,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: StyledMedia(
                image: Drawn(),
                aspectRatio: 1,
                style: const Style(width: 40),
                caption: const Text('A'),
              ),
            ),
          ),
        ),
      );
      final picture = tester.getRect(find.byType(Image));
      final caption = tester.getRect(find.text('A'));
      expect(picture.size, const Size(40, 40));
      direction == TextDirection.ltr
          ? expect(caption.left, picture.left)
          : expect(caption.right, picture.right);
    }
  });

  testWidgets('It says how the picture fills the space', (tester) async {
    BoxFit? fit() => tester.widget<RawImage>(find.byType(RawImage)).fit;
    await tester.pumpWidget(inBox(StyledMedia(image: Drawn())));
    expect(fit(), BoxFit.cover);
    await tester.pumpWidget(
      inBox(StyledMedia(image: Drawn(), fit: BoxFit.contain)),
    );
    await tester.pumpAndSettle();
    expect(fit(), BoxFit.contain);
  });

  testWidgets('A screen reader reads the picture and the caption', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final image in [Drawn(), null]) {
      await tester.pumpWidget(
        inBox(
          StyledMedia(
            image: image,
            semanticLabel: 'A hill',
            caption: const Text('On our last day'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.semantics.simulatedAccessibilityTraversal(), [
        isSemantics(label: 'A hill', isImage: true),
        isSemantics(label: 'On our last day', isImage: false),
        isSemantics(label: 'below'),
      ]);
    }
    await tester.pumpWidget(inBox(StyledMedia(image: Drawn())));
    await tester.pumpAndSettle();
    expect(tester.semantics.simulatedAccessibilityTraversal(), [
      isSemantics(label: 'below'),
    ]);
    semantics.dispose();
  });
}
