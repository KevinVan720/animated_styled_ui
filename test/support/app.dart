import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const ink = Color(0xFF1B1B1F), paper = Color(0xFFFFFFFF);
const blue = Color(0xFF1D4ED8), green = Color(0xFF15803D);
const red = Color(0xFFB91C1C), yellow = Color(0xFFFACC15);

/// How well one color can be seen on the other one, from 1 to 21. Both are as a
/// screen shows them, in 255 steps.
double contrast(Color a, Color b) {
  double lightOf(Color color) => Color(color.toARGB32()).computeLuminance();
  final one = lightOf(a), other = lightOf(b);
  return one > other
      ? (one + 0.05) / (other + 0.05)
      : (other + 0.05) / (one + 0.05);
}

/// Whether everybody can read a text with this [color] on what is [behind] it.
/// White texts are also fine on a strong color.
bool isReadable(Color color, Color behind) {
  final found = contrast(color, behind);
  final isStrong = HSVColor.fromColor(behind).saturation > 0.2;
  return found >= 4.5 || isStrong && color == paper && found >= 3;
}

/// An app that has no design system at all. Its page is light, or [isDark].
Widget app(
  Widget child, {
  bool isDark = false,
  StyledThemeData? theme,
  TextDirection direction = TextDirection.ltr,
  double textScale = 1,
  bool disableAnimations = false,
  bool isCentered = true,
  GlobalKey<NavigatorState>? navigator,
  String? fontFamily,
  Key? key,
}) {
  final text = isDark ? const Color(0xFFF2F2F5) : ink;
  return WidgetsApp(
    key: key,
    debugShowCheckedModeBanner: false,
    color: ink,
    navigatorKey: navigator,
    builder: (context, page) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: Directionality(
        textDirection: direction,
        child: ColoredBox(
          color: isDark ? const Color(0xFF121214) : paper,
          child: DefaultTextStyle(
            style: TextStyle(fontFamily: fontFamily, fontSize: 14, color: text),
            child: IconTheme(
              data: IconThemeData(color: text, size: 20),
              child: theme == null
                  ? page!
                  : StyledTheme(data: theme, child: page!),
            ),
          ),
        ),
      ),
    ),
    pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, _, _) => builder(context),
    ),
    home: isCentered ? Center(child: child) : child,
  );
}

/// Something that keeps a value, as the state of a page does.
class Keeper<T> extends StatefulWidget {
  const Keeper(this.first, {super.key, required this.builder});

  final T first;
  final Widget Function(T value, ValueChanged<T> onChanged) builder;

  @override
  State<Keeper<T>> createState() => KeeperState<T>();
}

class KeeperState<T> extends State<Keeper<T>> {
  late T value = widget.first;

  void set(T newValue) => setState(() => value = newValue);

  @override
  Widget build(BuildContext context) => widget.builder(value, set);
}

/// Something with a text in it that is there from the start.
class Prefilled extends StatefulWidget {
  const Prefilled(this.text, {super.key, required this.builder});

  final String text;
  final Widget Function(TextEditingController controller) builder;

  @override
  State<Prefilled> createState() => _PrefilledState();
}

class _PrefilledState extends State<Prefilled> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_controller);
}

extension Reading on WidgetTester {
  /// The value that a [Keeper] has.
  T kept<T>() => state<KeeperState<T>>(find.byType(Keeper<T>)).value;

  /// What the boxes in something look like, or will look like soon.
  List<Style> looksIn(Finder finder) => [
    for (final part in widgetList<Part>(
      find.descendant(of: finder, matching: find.byType(Part)),
    ))
      part.look,
  ];

  /// What the first box in something looks like, or will look like soon.
  Style lookIn(Finder finder, [int index = 0]) => looksIn(finder)[index];

  /// The style that a text really has at its first letter.
  TextStyle textStyleOf(String text) {
    final paragraph = renderObject<RenderParagraph>(
      find.descendant(
        of: find.text(text).first,
        matching: find.byType(RichText),
      ),
    );
    InlineSpan span = paragraph.text;
    var style = span.style!;
    while (span is TextSpan && span.text == null) {
      span = span.children!.first;
      style = style.merge(span.style);
    }
    return style;
  }

  /// Presses a key, and waits until everything has stopped.
  Future<void> pressKey(LogicalKeyboardKey key) async {
    await sendKeyEvent(key);
    await pumpAndSettle();
  }

  /// Presses the tab key at the end of a page, to get to its start.
  ///
  /// In a browser, this first leaves the app, so it takes two presses.
  Future<void> pressTabAtTheEnd() async {
    await pressKey(LogicalKeyboardKey.tab);
    if (kIsWeb) await pressKey(LogicalKeyboardKey.tab);
  }

  /// Presses a key that is for the text field with the focus, such as an arrow
  /// key. Returns whether the field has got it.
  ///
  /// It is false in a browser, which does the rest itself. There, it only has
  /// to get the key.
  Future<bool> pressKeyInField(LogicalKeyboardKey key) async {
    final isTaken = await sendKeyEvent(key);
    await pumpAndSettle();
    if (kIsWeb) expect(isTaken, isFalse, reason: 'It is for the browser.');
    return !kIsWeb;
  }

  /// What a screen reader knows about something, by its name.
  SemanticsNode heard(Pattern label) => {
    for (final node in find.semantics.byLabel(label).evaluate())
      // The content of something that opens has the same name.
      if (node.role != SemanticsRole.region) _all(node),
  }.single;

  /// The node that the [part] is heard with.
  SemanticsNode _all(SemanticsNode part) =>
      part.isMergedIntoParent ? _all(part.parent!) : part;

  /// The person who uses the device has asked for strong contrasts.
  void wantContrast() {
    platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  /// The person who uses the device has asked for less motion, as on an iPhone.
  void wantLessMotion() {
    platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  /// Puts a mouse over something.
  Future<TestGesture> hover(Finder finder) async {
    final mouse = await createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(getCenter(finder));
    await pumpAndSettle();
    return mouse;
  }

  /// Gives the window a size, for this test.
  void resize(Size size) {
    view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(view.reset);
  }
}
