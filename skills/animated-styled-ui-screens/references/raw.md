# What comes from ui_core

The components are built on ui_core. These names of it are parameters of components, or go around them, and `package:animated_styled_ui/animated_styled_ui.dart` has them too. For anything else that starts with `Raw`, an app needs ui_core itself.

## `DefaultRawWidgetsLocalizations`

The text in English, with no localizations package: American English's
dates, month first ("Nov 9, 2026"), as `DefaultMaterialLocalizations`
writes them.

An app extends it to word a message or write a date its own way, and
lists a delegate for its subclass first (see `RawWidgetsLocalizations`).

```dart
const DefaultRawWidgetsLocalizations().carouselSlideLabel(0, 3)
```

**`DefaultRawWidgetsLocalizations()`**

- `static Future<RawWidgetsLocalizations> load(Locale locale)`: Makes the English text: what `delegate` loads for any locale.
- `DefaultRawWidgetsLocalizations.delegate`: A delegate that loads English, for an app's `localizationsDelegates`.

## `RawBoardColumn`

A column of a `RawBoard`: its name and its cards, from the top.

**`RawBoardColumn(…)`**

- `required Object id`: The column's own key: `RawBoardPlace.column`.
- `required String label`: Its heading, and what a screen reader calls it.
- `required List<T> items`: Its cards, the first at the top.
- `Widget? labelWidget`: What the design system paints in place of `label` ("In progress, 3 of 5"); null: `label`.
- `Widget? trailing`: What stands at the end of its heading: a button that adds a card.
- `Widget? top`: What stands above its first card and scrolls with them: a field for a new card. As it appears the column scrolls to it.

## `RawBoardMove`

A card's move, for the app to make: take `item` out at `from`, then put it
in at `to`.

**`RawBoardMove(…)`**

- `required T item`: The card.
- `required RawBoardPlace from`: Where it is.
- `required RawBoardPlace to`: Where it goes, counted without the card: what `List.insert` takes after `List.removeAt`.

## `RawBoardPlace`

A place on a `RawBoard`: the `index`th card of `column`, from 0.

**`RawBoardPlace(…)`**

- `Object column`: The column's id (`RawBoardColumn.id`).
- `int index`: Its cards above this place.

## `RawBranchBackBehavior`

Where back goes from a branch at its root page.

- `RawBranchBackBehavior.firstDestination`: To the first destination, then out of the app (Material's rule).
- `RawBranchBackBehavior.history`: Back through the destinations chosen before, then out.
- `RawBranchBackBehavior.none`: Out of the app.

## `RawCarouselController`

Drives a `RawCarousel` from outside, as a `PageController` drives a
`PageView`: an app's own pager turns the carousel with `animateToPage`,
`jumpToPage`, `nextPage` and `previousPage`, and follows it through
`page`, which its listeners hear change, and `position`, which moves with
a swipe.

A carousel given one starts on its `page`; given another in its place, it
turns at once to the new one's `page`. Before a carousel takes it, and
after, `page` holds the slide last shown (`initialPage` at first) and the
turns do nothing (`hasClients`). It drives one carousel at a time.

The caller makes it and disposes it, after the carousel has gone, as a
`PageController`; a carousel never disposes the one it is given.

A carousel with your own pager, a dot per slide between previous and next
(for dots that follow a swipe as it moves, read `position` in a
`ValueListenableBuilder`):

**`RawCarouselController(…)`**

- `int initialPage = 0`: The slide a carousel given this controller first starts on.

- `int get page`: The slide shown: the one the carousel's `onPageChanged` last gave, so it changes as a turn or a swipe passes half way. Its change is told to the controller's listeners.
- `ValueListenable<double> get position`: Where the slides are, in slides, as they move, as `RawCarouselDetails.position` gives it: 1.5 is half way from slide 1 to slide 2. It is the fractional page, a double, not a `ScrollPosition`.
- `bool get hasClients`: Whether a carousel has this controller: until one has, the turns do nothing.
- `Future<void> animateToPage(int page, {RawMotion? motion})`: Turns the carousel to `page` on `motion`, or on the carousel's own `RawCarousel.motion` when null; under reduced motion it lands at once. A carousel that loops goes round the nearer way. A page past either end is that end. The future ends when the turn does: landed, taken over by another turn or a swipe, or gone with the carousel.
- `void jumpToPage(int page)`: Shows `page` at once, with no motion.
- `Future<void> nextPage({RawMotion? motion})`: Turns on one slide, as the carousel's next control does: at the last slide, round to the first when the carousel loops, else nothing.
- `Future<void> previousPage({RawMotion? motion})`: Turns back one slide, as the carousel's previous control does: at the first slide, round to the last when the carousel loops, else nothing.

## `RawChartValueFormat`

How a chart writes a value, on its axis, in what a screen reader hears
and in its table: in the reader's digits and separators (Arabic-Indic in
Arabic), at its scale's decimals (or `fractionDigits`), with a unit
(`prefix`, `suffix`), or as `RawChartValueFormat.custom` builds it.

A design system's own painter writes its ticks with `labelTicks` and a
value with `format`; `RawChart.valueFormat` and `RawPieChart.valueFormat`
take one. The unit is text the app gives, in the reader's language: a
format writes digits for the locale, not units.

```dart
const RawChartValueFormat(suffix: ' h')
    .format(4, RawWidgetsLocalizations.of(context))
```

**`RawChartValueFormat(…)`**

- `String prefix = ''`: What comes before the figure.
- `String suffix = ''`: What comes after the figure: a unit, with the space the language puts before it (' h').
- `int? fractionDigits`: The decimals of every value; null: a tick's scale's, else as many as the value has, up to three.

**`RawChartValueFormat.custom(…)`**: A value as `builder` writes it, from the figure in the reader's digits
(a compact 1.2k past a thousand, say).

- `RawChartValueBuilder builder`
- `fractionDigits`: as in `RawChartValueFormat`

- `String format(double value, RawWidgetsLocalizations localizations, {int? fractionDigits})`: `value` as text for `localizations`, with `fractionDigits` decimals when this format sets none (a scale's tick's).
- `List<RawScaleTick> labelTicks(List<RawScaleTick> ticks, RawWidgetsLocalizations localizations)`: `ticks` labelled by this format, each at its scale's decimals.

## `RawChatMessage`

One chat message: `builder` draws the bubble, its sender, time and
status from the `RawChatMessageDetails`; the message says it as one
sentence.

**Runs**

Consecutive messages of one sender close in time form a run, its
bubbles close together with their shared corners tight, the sender's
name over the first and the time under the last. `runPositionsOf` works
out each message's `RawChatRunPosition` from a list of messages, and
`breaksOf` where a time heading ("Today 9:41") goes between them.

**Screen reader**

One node: the sender (`sender`, or "You" for an outgoing message), the
message (`text`), the time and the status in words ("You, See you at
six, 9:41 AM, Read"); `semanticLabel` says it in other words. The words the
builder paints are not read a second time. What a person can press in the
message keeps its own node inside the message's (a link, a picture that
opens, a reaction), so a screen reader finds and presses it on every
platform, the web too, and it says when it has the focus.

A failed message's retry button is one of them: the `RawButton` whose
`onPressed` is `RawChatMessageDetails.retry`, or a button named
`RawWidgetsLocalizations.retryButtonLabel`.

A failed message with `onRetry` whose builder draws no such button offers
"Try again" (`RawWidgetsLocalizations.retryButtonLabel`) itself: as an
action of its node, or on the web, which has none, as a button along its
foot. Inside a `MergeSemantics` it is an action too, which the web leaves
out.

**Menu**

A `RawContextMenu` round the message gives its commands (copy, reply,
delete, retry) to a long press, a right click, Shift+F10 and a screen
reader's "Show menu".

No Material part matches: the runs follow Fluent UI's chat
(`ChatItem.attached`: top, middle, bottom), the statuses the messaging
apps' (sending, sent, delivered, read, not sent).

**`RawChatMessage(…)`**

- `required RawChatSide side`: Who sent it.
- `required String text`: The message as a screen reader says it: its text, or a description of what it holds ("Photo").
- `required RawChatMessageBuilder builder`: Draws the message.
- `RawChatRunPosition position = RawChatRunPosition.single`: Where it sits in its run (`runPositionsOf`).
- `String? sender`: Who sent an incoming message ("Ana"); null: not said. An outgoing message is the app user's: "You".
- `DateTime? time`: When it was sent; null: not said.
- `RawChatStatus? status`: What became of an outgoing message; null: not said. An incoming message has none.
- `VoidCallback? onRetry`: Sends a failed message again; null: no retry.
- `bool? alwaysUse24HourFormat`: Whether `time` is written on a 24-hour clock; null: the platform's setting (`MediaQuery.alwaysUse24HourFormatOf`).
- `String? semanticLabel`: The whole sentence a screen reader hears, in place of the one made from the sender, `text`, the time and the status; null: that one.

- `static List<RawChatRunPosition> runPositionsOf<T>(List<T> messages, {required Object? Function(T message) senderOf, required DateTime Function(T message) timeOf, Duration within = const Duration(minutes: 5), Duration breakAfter = const Duration(hours: 1)})`: Each message's place in its run, for `messages` in the order they were sent: a run is one sender's messages (`senderOf`), each sent within `within` (five minutes by default) of the one before, not broken by a time heading (`breaksOf` with `breakAfter`).
- `static List<bool> breaksOf<T>(List<T> messages, {required DateTime Function(T message) timeOf, Duration after = const Duration(hours: 1)})`: Whether a time heading goes before each of `messages`, in the order they were sent: before the first, before the first of a new day, and after a silence of `after` (an hour by default).

## `RawChatRunPosition`

Where a `RawChatMessage` sits in a run of one sender's messages.

- `RawChatRunPosition.single`: Alone.
- `RawChatRunPosition.first`: The first of a run.
- `RawChatRunPosition.middle`: Between the first and the last.
- `RawChatRunPosition.last`: The last of a run.

## `RawChatStatus`

What became of an outgoing `RawChatMessage`.

- `RawChatStatus.sending`: On its way.
- `RawChatStatus.sent`: Sent.
- `RawChatStatus.delivered`: Reached the other side.
- `RawChatStatus.read`: Read by the other side.
- `RawChatStatus.failed`: Not sent: the design system offers a retry.

## `RawCodeLine`

One line of a `RawCodeBlock`.

**`RawCodeLine(…)`**

- `String text`: The line, without its line break.
- `RawLineChange? change`: Whether a change adds the line or takes it away; null: neither.
- `int? number`: Its number; null: one more than the line's before. A line taken away isn't counted and shows none of its own.
- `InlineSpan? span`: The line in its colours, the same letters as `text`; null: plain.

- `static List<RawCodeLine> of(String code)`: The lines of `code`.
- `static String textOf(Iterable<RawCodeLine> lines)`: What a copy of `lines` holds: the code as it stands after the change, without numbers, signs or the lines taken away.

## `RawConfirmCallback`

What a `RawSlideToConfirm` or a `RawHoldToConfirm` does once it is
confirmed; a `Future` is waited for.

`FutureOr<void> Function()`

## `RawConfirmErrorCallback`

Hears what a confirmation failed with.

`void Function(Object error, StackTrace stack)`

## `RawDateRange`

A range of days, `start` to `end` inclusive; `end` is null while only
the start is chosen.

**`RawDateRange(…)`**

- `DateTime start`: The first day.
- `DateTime? end`: The last day, or null while the range is half chosen.

- `bool get isComplete`: Whether both ends are chosen.
- `bool contains(DateTime day)`: Whether `day` is in it (its start alone while half chosen).
- `int get dayCount`: How many days it spans, a daylight-saving change aside.

## `RawDensity`

How compact a design system's controls stand, as Material's
`VisualDensity`: each step of `vertical` takes `heightStep` from a
control's height and each step of `horizontal` `paddingStep` from its
padding at either side; negative steps tighten, positive ones loosen, as
many as a design system or an app gives. A height or padding never goes
under the `least` its caller passes (0 unless it passes its own minimum).

Density tightens a control's visible box, never its tap target
(`RawTapTargets`): a compact visible box stands in the same target, with
more room round it.

```dart
final height = RawDensity.compact.height(44); // 36
```

**`RawDensity(…)`**

- `double horizontal = 0`: How many `paddingStep`s it adds to a control's padding at either side; negative takes them off.
- `double vertical = 0`: How many `heightStep`s it adds to a control's height; negative takes them off.
- `double heightStep = 4`: What a step of `vertical` adds to a control's height.
- `double paddingStep = 2`: What a step of `horizontal` adds to a control's padding at either side.

- `RawDensity.standard`: No steps: the density the design system's controls are built at.
- `RawDensity.comfortable`: One step in: a step off a control's height.
- `RawDensity.compact`: Two steps in: two steps off a control's height and its padding.
- `static RawDensity defaultDensityForPlatform(TargetPlatform platform)`: The density `platform` expects, as Material's: `compact` on macOS, Windows and Linux, `standard` on Android, iOS and Fuchsia.
- `static RawDensity get adaptivePlatformDensity`: `defaultDensityForPlatform` for the running platform.
- `double get heightDelta`: What it adds to a control's height.
- `double get paddingDelta`: What it adds to a control's padding at either side.
- `double height(double height, {double least = 0})`: `height` at this density, at least `least` (0 unless the caller passes its own minimum).
- `EdgeInsets padding(EdgeInsets padding, {double least = 0})`: `padding` at this density, its sides at least `least` (or as they were, when less; 0 unless the caller passes its own minimum; top and bottom at least half of it).

## `RawForm`

A `Form` that, on a submit that fails, shows every error, moves focus to
the first field that is wrong (scrolling it into view) and tells a
screen reader how many fields need attention; after that, errors update
as the reader edits.

```dart
RawForm(onSubmitted: () {}, child: const SizedBox())
```

**`RawForm(…)`**

- `required Widget child`: The fields, laid out by the caller.
- `VoidCallback? onSubmitted`: Called by `RawFormState.submit` when every field is fine, after each field's `onSaved`.
- `String Function(int count)? problemsMessage`: What a screen reader hears when `count` fields are wrong; null: `RawWidgetsLocalizations.formProblemsMessage`.

- `static RawFormState? maybeOf(BuildContext context)`: The nearest form's state, or null.
- `static RawFormState of(BuildContext context)`: The nearest form's state.

## `RawFormField`

A `FormField` whose control `RawForm` can focus: give `focusNode`
to the control.

It validates and registers; it draws no label, help or error and adds
nothing to the semantics tree. Build a `RawInputDecorator` in `builder` and
pass it the field's `errorText`, so the error is shown and read as the
control's hint.

An error the server sent back for the value goes in `forceErrorText`:
it is the field's error while it is set, `validator` not asked, and a
failed submit focuses the field as for its own error.

```dart
RawFormField<String>(
  validator: (value) => (value ?? '').isEmpty ? 'Required' : null,
  builder: (field) => Text(field.errorText ?? ''),
)
```

**`RawFormField(…)`**

- `required FormFieldBuilder<T> builder`
- `FocusNode? focusNode`: The control's focus, which a failed submit moves to the first field that is wrong. The caller's, who disposes it; the form only requests it.
- `initialValue`: as in Flutter's `FormField`
- `validator`: as in Flutter's `FormField`
- `onSaved`: as in Flutter's `FormField`
- `autovalidateMode`: as in Flutter's `FormField`
- `enabled`: as in Flutter's `FormField`
- `forceErrorText`: as in Flutter's `FormField`
- `restorationId`: as in Flutter's `FormField`

## `RawFormState`

The state of a `RawForm`: submit and reset it.

- `bool submit()`: Validates every field; when all are fine saves them and calls `RawForm.onSubmitted` and returns true, else focuses the first that is wrong and returns false.
- `void reset()`: Clears every field back to its initial value and hides the errors.

## `RawGlyph`

A glyph's role: what it says (back, close, a check), not how it looks.

Roles are open: the ones here are what parts share; a design system adds
its own (`static const lamp = RawGlyph('appliance.lamp')`). A role is one
const, equal only to itself, so const maps of roles compile.

```dart
const RawGlyph('appliance.lamp')
```

**`RawGlyph(…)`**

- `String name`: Its name, for diagnostics and a missing role's message.
- `bool directional = false`: Whether it points along the reading direction (back, forward, a chevron to the start or end): `RawGlyphs.build` mirrors it right to left. Drawn as it reads left to right.

- `RawGlyph.back`: Back: an arrow to the start.
- `RawGlyph.forward`: Forward: an arrow to the end.
- `RawGlyph.close`: Close: a cross.
- `RawGlyph.menu`: A menu: three lines.
- `RawGlyph.more`: More actions: an ellipsis.
- `RawGlyph.expand`: Expand: a chevron down.
- `RawGlyph.collapse`: Collapse: a chevron up.
- `RawGlyph.dropdown`: A dropdown's arrow.
- `RawGlyph.chevronStart`: A chevron to the start (a previous page, a month back).
- `RawGlyph.chevronEnd`: A chevron to the end (a row that opens, a month on).
- `RawGlyph.check`: A check mark.
- `RawGlyph.indeterminate`: A checkbox's mixed state: a dash.
- `RawGlyph.search`: Search: a magnifier.
- `RawGlyph.clear`: Clear a field.
- `RawGlyph.calendar`: A date's calendar.
- `RawGlyph.clock`: A time's clock.
- `RawGlyph.reveal`: Show a hidden password.
- `RawGlyph.conceal`: Hide a shown password.
- `RawGlyph.sortAscending`: A column sorted up.
- `RawGlyph.sortDescending`: A column sorted down.
- `RawGlyph.sortable`: A column that sorts, not sorted yet.
- `RawGlyph.dragHandle`: A row's grip, to drag it.
- `RawGlyph.add`: Add: a plus.
- `RawGlyph.remove`: Remove: a minus.
- `RawGlyph.upload`: Upload a file.
- `RawGlyph.busy`: Busy: work under way.
- `RawGlyph.info`: Information.
- `RawGlyph.success`: Success.
- `RawGlyph.warning`: A warning.
- `RawGlyph.error`: An error.
- `RawGlyph.values`: The roles parts share, in the order above: what a design system's full set draws.

## `RawGlyphs`

A design system's glyphs, by role: what its parts draw for back, close, a
chevron.

Each glyph is drawn in the `IconTheme`'s size and colour, as an `Icon`
is, and left out of the semantics tree: a part says what it does in a
label. A `RawGlyph.directional` role is drawn as it reads left to right
and mirrored right to left. A role the set lacks asserts in a debug build
and draws an empty box of the icon size in release.

A design system's theme holds its set; an app swaps roles with `merge`
(`theme.glyphs.merge(RawGlyphs.icons({RawGlyph.close: myClose}))`). A
design system's own set may extend this class and add roles of its own.

```dart
RawGlyphs({RawGlyph.close: (context) => const Text('×')})
    .merge(RawGlyphs.text(const {RawGlyph.check: '✓'}))
```

**`RawGlyphs(…)`**

- `Map<RawGlyph, WidgetBuilder> builders = const {}`

**`RawGlyphs.icons(…)`**: Glyphs drawn from an icon font: each role an `Icon` of its `IconData`.

```dart
const RawGlyphs.icons({
  RawGlyph.close: IconData(0xe16a, fontFamily: 'MaterialIcons'),
})
```

- `Map<RawGlyph, IconData> icons`

**`RawGlyphs.text(…)`**: Glyphs drawn as characters (a terminal's `>` and `x`): each role its
text, at the icon size in the icon colour, in `style` (its family and
weight; a size or colour given there wins), centred in a square of the
icon size. A directional role's text is laid out left to right and the
set mirrors it, so a bracket the text engine would mirror flips once.

```dart
RawGlyphs.text(const {
  RawGlyph.close: 'x',
  RawGlyph.chevronEnd: '>',
}, style: const TextStyle(fontFamily: 'monospace'))
```

- `Map<RawGlyph, String> glyphs`
- `TextStyle? style`

- `RawGlyphs.empty`: The empty set.
- `Iterable<RawGlyph> get roles`: The roles it draws.
- `bool has(RawGlyph glyph)`: Whether it draws `glyph`.
- `Widget build(BuildContext context, RawGlyph glyph)`: `glyph`, drawn in the `IconTheme`'s size and colour, left out of the semantics tree, and mirrored right to left when it is directional. The glyph is built where the returned widget is placed, under a `Builder` of its own, as an `Icon` reads its theme where it stands: an `IconTheme.merge` or a `Directionality` between `context` and the glyph reaches it, and a builder role is handed the `Builder`'s context.
- `RawGlyphs merge(RawGlyphs? other)`: This set with `other`'s roles over it: `theme.glyphs.merge(app's)`.

## `RawLineChange`

What a change does to a line of code.

- `RawLineChange.added`: The line is new.
- `RawLineChange.removed`: The line is taken away.

## `RawMention`

A piece of a text that stands for something: a person, a date, a file.

**`RawMention(…)`**

- `required int start`: Where it starts in the text.
- `required String text`: Its words, as they stand in the text ("@Ada Lovelace").
- `Object? value`: What it stands for: the app's own (`RawMentionOption.value`).
- `String? sign`: The sign it was chosen with (`RawMentionTrigger.sign`).

- `int get end`: Where it ends in the text, after its last letter.

## `RawMentionOption`

One line of a mentions list: what is chosen with it.

```dart
RawMentionOption('@Ada Lovelace', title: 'Ada Lovelace', value: 7)
```

**`RawMentionOption(…)`**

- `String text`: What stands in the text once it is chosen; null for a list or an action.
- `_title`
- `String? subtitle`: A second, quieter line.
- `Widget? leading`: What stands before the title: an avatar, an icon.
- `Object? value`: What the piece stands for: the app's own (`RawMention.value`).

**`RawMentionOption.list(…)`**: Opens a list of its own, headed `title`, in place of this one: `options`
that typing filters, or a `search`.

- `String title`
- `List<RawMentionOption> options = const []`: The lines of its own list (`RawMentionOption.list`).
- `RawOptionSearch<RawMentionOption>? search`: Finds the lines of its own list (`RawMentionOption.list`).
- `subtitle`, `leading`: as in `RawMentionOption`

**`RawMentionOption.action(…)`**: Takes the typed sign away and runs `onSelected`: "Attach a file".

- `String title`
- `required VoidCallback onSelected`: What an action does (`RawMentionOption.action`).
- `subtitle`, `leading`: as in `RawMentionOption`

- `String get title`: What the list shows, and what typing is matched with: the title given, or the `text`.
- `bool get isList`: Whether it opens a list of its own: the time to draw an arrow.

## `RawMentionTrigger`

A sign that opens a list as it is typed, at the start of a word: "@" for
people, "/" for commands.

```dart
RawMentionTrigger('@', label: 'People', search: (words) async => const [])
```

**`RawMentionTrigger(…)`**

- `String sign`: The sign. Its full-width form, which Japanese and Chinese keyboards type, counts too.
- `String? label`: What heads the list ("People"), and what a screen reader calls it.
- `List<RawMentionOption> options = const []`: The lines, when there is no `search`. Typing keeps those with a word that starts so.
- `RawOptionSearch<RawMentionOption>? search`: Finds the lines for the words after the sign, in place of `options`.
- `Duration? debounceDuration`: How long typing rests before a search runs, this sign's or that of a list it opens; null: it runs at every change.

## `RawMentionsController`

The text of a field with mentions, and the pieces in it.

A piece is text like any other, so it is copied, read out and wrapped like
it, but it stays whole: the caret goes past it in one step, a selection
takes all of it, and Backspace or Delete takes it away at once.

```dart
final comment = RawMentionsController();
List<Object?> people() => [for (final m in comment.mentions) m.value];
```

**`RawMentionsController(…)`**

- `text`: as in Flutter's `TextEditingController`
- `Iterable<RawMention> mentions = const []`

- `List<RawMention> get mentions`: The pieces in the text, in its order.
- `void startMention(String sign)`: Types `sign` at the caret, after a space where one is needed, and opens its list: for a button beside the field. The field takes the focus.

## `RawMeterPart`

One part of a `RawPartsMeter`: what it is called and how much of the whole
it takes.

**`RawMeterPart(…)`**

- `String label`: What the part is called ("Photos").
- `double value`: How much it takes, in the unit of `RawPartsMeter.total`. Under 0 it counts as nothing.
- `Color? color`: The app's own colour for it; null: the design system gives one.

## `RawMotionMode`

How much a part moves: as its design, reduced, or not at all.

- `RawMotionMode.full`: Every motion as its token says.
- `RawMotionMode.reduced`: Reduced, as a reader's Reduce Motion asks: a spatial spring is critically damped (nothing overshoots) and no slower, a timed one keeps its time on a curve that does not overshoot, an effects motion (a fade, a colour) ends within 100 ms; parts that hold still under Reduce Motion (a carousel, a page transition) hold still.
- `RawMotionMode.off`: None: every spring and timing lands at its end at once.

## `RawMotionScope`

The motion an app asks for below it: `RawMotionMode.off` turns every
part's motion off (a test's screenshots, a kiosk, an app's own setting),
`RawMotionMode.reduced` reduces it as a reader's Reduce Motion does.

The reader's own setting still holds: `of` gives the stricter of the
two, so a scope of `RawMotionMode.full` never undoes a reader's Reduce
Motion. A scope inside another replaces it for its subtree, as a theme
does.

```dart
const RawMotionScope(mode: RawMotionMode.off, child: Text('App'))
```

**`RawMotionScope(…)`**

- `required RawMotionMode mode`: The motion the app asks for.
- `required child`: as in Flutter's `InheritedTheme`

- `static RawMotionMode of(BuildContext context)`: The motion in force at `context`: the stricter of the nearest scope's `mode` (`RawMotionMode.full` without one) and the reader's Reduce Motion (`RawMotionMode.reduced` when they asked for it). `context` builds again when either changes.

## `RawPopoverAlign`

How a surface lines up with its anchor along the side it sits on.

- `RawPopoverAlign.start`: Their start edges line up (left edges in left-to-right text; top edges beside the anchor).
- `RawPopoverAlign.center`: Their centres line up.
- `RawPopoverAlign.end`: Their end edges line up.

## `RawPopoverPlacement`

Where a surface goes relative to its anchor.

**`RawPopoverPlacement(…)`**

- `RawPopoverSide side = RawPopoverSide.below`: The side it prefers.
- `RawPopoverAlign align = RawPopoverAlign.start`: How it lines up along that side.
- `double gap = 4`: Space between anchor and surface.
- `double margin = 8`: The least space between the surface and the screen's edge (beyond the safe area).
- `bool flip = true`: Whether it may move to the opposite side when its own lacks room. A leading-aligned menu with `matchAnchorWidth` can also align its trailing edge with the anchor to fit the screen. A trailing-aligned menu shifts only as far as the screen margin requires.
- `double preferredExtent = 200`: The room it wants on its side before it flips: it flips when its side has less than this (or than its own extent, when shorter) and the opposite side has more. With `fit` at `RawPopoverFit.whole`, it wants its whole extent instead, once measured.
- `RawPopoverFit fit = RawPopoverFit.scroll`: Whether it shrinks to the room on its side and scrolls (`RawPopoverFit.scroll`, a list's, the default) or wants its whole extent there before it picks the side (`RawPopoverFit.whole`, a calendar's or a grid's).
- `bool matchAnchorWidth = true`: Whether, above or below the anchor, it is a list opened from a field (a select's, a combobox's, a menu from a form field): as wide as the anchor, wider only as far as its widest item needs, up to `maxWidth`, never to the screen; with `align` at `RawPopoverAlign.start` it starts on the anchor's leading edge. Its width is set before its first frame, so a reveal inside it (an `Align` or a `SizeTransition` growing its height) stays under the field from the start. On by default; a popover that keeps its own width (a calendar under a date field, a picker) turns it off and sizes itself, its reveals sized to their child (`widthFactor: 1`) so they never spread to the overlay's width. Beside the anchor it has no effect. The widest item is read from the surface's intrinsic width, as `IntrinsicWidth` reads it: rows in a `Column` (in a `SingleChildScrollView` when they may scroll) say their width. A lazy list (a `ListView`) can't say it before it lays out, so it keeps the anchor's width.
- `double maxWidth = 320`: With `matchAnchorWidth`, the widest the surface grows past its anchor to fit its widest item, in logical pixels; an anchor wider than this keeps its own width. A long item past it wraps or fades, as the design system draws it.

## `RawPopoverSide`

Which side of the anchor a surface sits on. `start` and `end` follow the
text direction.

- `RawPopoverSide.below`: Under the anchor.
- `RawPopoverSide.above`: Over the anchor.
- `RawPopoverSide.start`: Before the anchor in reading order (left in left-to-right text).
- `RawPopoverSide.end`: After the anchor in reading order.
- `RawPopoverSide get opposite`: The side across the anchor.
- `bool get isVertical`: Whether the surface sits above or below.

## `RawRangeValues`

A range's two ends.

**`RawRangeValues(…)`**

- `double start`: Its lower end.
- `double end`: Its upper end.

## `RawTapTargetScope`

Declares the `targets` a design system's controls stand at for the
subtree, as a theme does; `RawTapTargets.of` reads them.

```dart
RawTapTargetScope(
  targets: RawTapTargets.material,
  child: const Text('App'),
)
```

**`RawTapTargetScope(…)`**

- `required RawTapTargets targets`: The minimum tap targets for the controls below this widget.
- `required child`: as in Flutter's `InheritedTheme`

## `RawTapTargets`

The least area a tap must reach on a control, by what reaches it: 40 by
40 for a finger and 24 by 24 for a pointer, unless a design system or an
app sets its own.

24 is WCAG 2.2's minimum (success criterion 2.5.8, level AA). 40 sits
between it and the platforms' guidelines, Android's 48 and Apple's 44, so
a dense design stays usable by touch. To follow a platform's guideline,
set `material` (48) or `cupertino` (44) with a `RawTapTargetScope` round
the app; screens then meet Flutter's `androidTapTargetGuideline` or
`iOSTapTargetGuideline`. `RawTapTargetPadding` lays a control out at the
size, and `DesignTapTargetCheck` in `package:ui_core_test` holds every
screen to it. Density never shrinks the target: a compact control keeps
it, with more room round its visible box.

```dart
RawTapTargetScope(targets: RawTapTargets.material, child: app)
```

**`RawTapTargets(…)`**

- `Size touch = const Size.square(40)`: The least area a finger's tap reaches.
- `Size pointer = const Size.square(24)`: The least area a pointer's click reaches.
- `RawInput? input`: What reaches the controls; null: by the platform (`RawInput.forPlatform`).

- `RawTapTargets.fallback`: The sizes when nothing sets its own: 40 for a finger, 24 for a pointer, the input by platform.
- `RawTapTargets.material`: Android's and Material's guideline: 48 by 48 for a finger, Material's `kMinInteractiveDimension`; 24 by 24 for a pointer.
- `RawTapTargets.cupertino`: Apple's guideline for iOS and iPadOS: 44 by 44 points for a finger; 24 by 24 for a pointer.
- `RawInput inputOn([TargetPlatform? platform])`: What reaches the controls on `platform` (the running one when null).
- `Size sizeFor(RawInput input)`: The least size for `input`.
- `Size sizeOn([TargetPlatform? platform])`: The least size for what reaches the controls on `platform` (the running one when null).
- `static RawTapTargets of(BuildContext context)`: The minimum tap targets in effect at `context`: the nearest `RawTapTargetScope`'s, else `fallback`. Where they set no `input`, what reaches the controls follows the platform `RawPlatformScope.of` gives at `context`, as Material's tap targets follow `ThemeData.platform`; a platform given to `inputOn` or `sizeOn` still wins.
- `static RawTapTargets? maybeOf(BuildContext context)`: The nearest `RawTapTargetScope`'s minimum tap targets, or null when there is none.

## `RawTimeOfDay`

A time of day with no date: an hour (0–23), a minute and a second.

ui_core's own, as Flutter's `TimeOfDay` is Material's; a time field
(`RawTimeField`) takes and gives one.

```dart
Text(
  RawWidgetsLocalizations.of(context)
      .formatTimeOfDay(const RawTimeOfDay(hour: 15, minute: 5)),
)
```

**`RawTimeOfDay(…)`**

- `required int hour`: The hour, 0 to 23.
- `required int minute`: The minute, 0 to 59.
- `int second = 0`: The second, 0 to 59.

**`RawTimeOfDay.fromDateTime(…)`**: `time`'s hour, minute and second.

- `DateTime time`

- `int get hourOfPeriod`: The hour on a 12-hour clock, 1 to 12.
- `bool get isPm`: Whether it is after noon (12:00 to 23:59).
- `RawTimeOfDay replacing({int? hour, int? minute, int? second})`: This time with the given parts changed.
- `bool isBefore(RawTimeOfDay other)`: Whether it comes before `other` in the day.
- `bool isAfter(RawTimeOfDay other)`: Whether it comes after `other` in the day.

## `RawToastClosedReason`

Why a toast left.

- `RawToastClosedReason.timeout`: Its time ran out.
- `RawToastClosedReason.action`: Its action ran.
- `RawToastClosedReason.dismissed`: It was dismissed: its close control, Escape, a screen reader's dismiss or `RawToasterState.dismiss`.
- `RawToastClosedReason.swiped`: It was swiped away.
- `RawToastClosedReason.cleared`: `RawToasterState.clear` removed it, shown or waiting.

## `RawViewerImage`

A picture for a `RawImageViewerRoute`, with what the viewer says about it.

```dart
const RawViewerImage(
  NetworkImage('https://example.com/bison.jpg'),
  title: 'Bison calf',
  caption: 'Yellowstone',
)
```

**`RawViewerImage(…)`**

- `ImageProvider imageProvider`: Loads the picture; null with `RawViewerImage.builder`.
- `String? title`: Its name.
- `String? caption`: A line about it.
- `String? semanticLabel`: What a screen reader says for it; null: the `title`.
- `ImageProvider? thumbnail`: A small copy, shown where the picture is small and until the large one is there; null: the picture itself.

**`RawViewerImage.builder(…)`**: A picture that `builder` paints, `size` large: a drawing, a map, a page.

Two pictures are the same when their builders are, so a small picture is
found again only when the builder is a function that stays: a method or a
top-level function, not one written in `build`.

- `WidgetBuilder builder`: Paints the picture; null where `imageProvider` loads it.
- `required Size size`: How large `builder`'s picture is.
- `title`, `caption`, `semanticLabel`, `thumbnail`: as in `RawViewerImage`

## `RawWidgetsLocalizations`

The text a design system shows or says on its own. The behaviours' text:
the names a screen reader hears for a part with no text of its own (a
carousel, a sheet's barrier, a split view's handle) and the messages they
announce (a slide turned, a row moved, the results found), each also a
parameter on its behaviour, which a null leaves to this. And the general
labels a design system shows or says by itself (Cancel, Close, Today,
Next month, "2 of 5"), under `MaterialLocalizations`' names where Flutter
has the label, so a design system built on any app (`MaterialApp`,
`CupertinoApp`, `WidgetsApp`) has them.

`of` reads the nearest `Localizations`' instance, and English
(`DefaultRawWidgetsLocalizations`) when there is none, so nothing needs
setting up.

ui_core speaks 30 languages (`supportedLocales`): an app adds `delegates`
to its `localizationsDelegates` (this text's `delegate`, and
`widgetsDelegate`, Flutter's `WidgetsLocalizations` in the same
languages), beside `GlobalMaterialLocalizations`' or its own, and its
parts speak the app's language, with its dates, its
digits and its plurals. The labels ui_core shares with
`MaterialLocalizations` (Cancel, Today, Next month, …) are Flutter's own
translations; the rest are ui_core's, awaiting review by native speakers
(the package's README lists them). A locale it does not speak gets
English.

Dates follow the app's locale, as `MaterialLocalizations`' do: English
writes the month first ("Nov 9, 2026", a field's M/d/y), as American
English does, and so does `DefaultRawWidgetsLocalizations`; the English
of a region Material speaks (`Locale('en', 'GB')`, Australia's, Canada's,
Ireland's, India's, New Zealand's, Singapore's, South Africa's) writes its
own, British English the day first ("9 Nov 2026", dd/MM/y), its week from
Monday and its time on a 24-hour clock. An app that serves a region lists
it in its `supportedLocales`, since Flutter resolves the device's locale
to a listed one only.

An app that words a message its own way extends
`DefaultRawWidgetsLocalizations`, overriding the text it changes, and adds
a delegate for its subclass, as it does for `WidgetsLocalizations`.
Extending it, rather than implementing this class, keeps a label added in
a later minor version in English until the app words it. A date format
of the app's own is changed the same way: its subclass overrides
`formatMediumDate` and `dateFieldPattern` together (a shown day and a
typed one in one order), and its delegate comes first in the app's
`localizationsDelegates`.

```dart
Localizations(
  locale: const Locale('en'),
  delegates: const [
    DefaultRawWidgetsLocalizations.delegate,
    DefaultWidgetsLocalizations.delegate,
  ],
  child: Builder(
    builder: (context) =>
        Text(RawWidgetsLocalizations.of(context).carouselLabel),
  ),
)
```

**`RawWidgetsLocalizations()`**

- `static RawWidgetsLocalizations of(BuildContext context)`: The text for `context`'s locale: the nearest `Localizations`' `RawWidgetsLocalizations`, else English. ui_core's own text (`DefaultRawWidgetsLocalizations` and its translations) words the text selection menu for the platform `RawPlatformScope.of` gives at `context`, as Material's menu follows `ThemeData.platform`: Apple's words on iOS and macOS. An app's own subclass words it for the device's platform, unless it reads `RawPlatformScope` itself.
- `static RawWidgetsLocalizations forLocale(Locale locale)`: The text for `locale`: its language's (Traditional Chinese for `zh` written in Hant, or in Taiwan, Hong Kong or Macau), else English. An English region Material speaks (`Locale('en', 'GB')`, …) keeps English's text with its own dates, times and numbers; any other English is `DefaultRawWidgetsLocalizations`, month first.
- `RawWidgetsLocalizations.supportedLocales`: The languages ui_core speaks: English, and 29 more. An app that serves an English region's dates (`Locale('en', 'GB')`, …) lists that locale as well.
- `RawWidgetsLocalizations.delegate`: Loads the text for an app's locale (`forLocale`), for its `localizationsDelegates`. It takes every locale: one ui_core does not speak loads English, so a design system's parts are never left without text, and Flutter warns of no missing delegate (the text falls back as `WidgetsLocalizations`' does).
- `RawWidgetsLocalizations.widgetsDelegate`: Loads Flutter's `WidgetsLocalizations` in ui_core's languages, Flutter's own translations (flutter_localizations'): the words of a reorderable list's moves, of a text field's menu and of a search's results, and the reading direction, right to left in Arabic, Persian, Hebrew and Urdu. An app without flutter_localizations adds it to its `localizationsDelegates` (or adds `delegates`), and `WidgetsApp`'s own English is left for the languages ui_core does not speak. An app's `GlobalWidgetsLocalizations.delegate` listed before it still wins, as the first delegate for a type does.
- `RawWidgetsLocalizations.delegates`: `delegate` and `widgetsDelegate`, for an app's `localizationsDelegates`.

  ```dart
  WidgetsApp(
    color: const Color(0xFF000000),
    localizationsDelegates: RawWidgetsLocalizations.delegates,
    supportedLocales: RawWidgetsLocalizations.supportedLocales,
    builder: (context, child) => const Text('App'),
  )
  ```

## `RawWorkState`

Where a piece of work stands, for a `RawWorkMark`.

- `RawWorkState.waiting`: Not begun.
- `RawWorkState.working`: Under way.
- `RawWorkState.needsYou`: Held up until its reader answers.
- `RawWorkState.paused`: Held up by its reader, to go on later.
- `RawWorkState.done`: Finished.
- `RawWorkState.failed`: Given up: something went wrong.
