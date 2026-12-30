# animated_styled_ui

A design system for Flutter without a look of its own: buttons, forms, navigation,
lists, tables, dialogs, charts and everything else that an app needs. All of it works at
once, and only waits for your styles. One color is enough, and whatever you change, it
moves there smoothly.

<img src="https://raw.githubusercontent.com/KevinVan720/animated_styled_ui/main/screenshots/demo.webp" width="840" alt="Stint, a planner for a team and its agents: the first page on a computer, and a chat on a phone. Every few seconds, everything on both turns into another look: violet gradients, thick black lines, pink petals, lines drawn by hand, and green cut corners.">

[Example app](https://github.com/KevinVan720/animated_styled_ui/tree/main/example) ·
[Stint, a whole app](https://github.com/KevinVan720/animated_styled_ui/tree/main/stint) ·
[API reference](https://pub.dev/documentation/animated_styled_ui/latest/)

## Install

```sh
flutter pub add animated_styled_ui
```

If a coding agent works on your app, give it the guide that comes with the package. It
says which component is for what, what each of them can do, how to give an app its own
look, and how to check a page:

```sh
dart run skills@ get --skill animated-styled-ui-screens
```

If your app has no folder for your agent yet, add `--agent claude`, `cursor`, `codex` or
another one that this command knows. Run it again whenever you upgrade the package.

## A first app

```dart
import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

void main() => runApp(
  const StyledApp(
    title: 'Books',
    home: StyledScaffold(
      appBar: StyledAppBar(title: 'Books'),
      body: StyledListTile(title: Text('Middlemarch')),
    ),
  ),
);
```

If your app stays a `MaterialApp` or a `CupertinoApp`, you can use every component in
there, too. See [In an app that you have already](#in-an-app-that-you-have-already).

## What's inside

| | |
| --- | --- |
| **App** | app, host, page route, scaffold, app bar, app shell, theme |
| **Navigation** | navigation bar, navigation rail, navigation drawer, tab bar, breadcrumb, pagination, step progress, page dots, menu bar, command palette |
| **Actions** | button, floating button, icon button, toggle, button group, toggle group, split button, slide to confirm, hold to confirm, toolbar, link, keyboard key |
| **Forms** | text field, search field, password field, number field, one-time code, select, combobox, multi-select, checkbox, checkbox group, radio group, switch, slider, range slider, segmented button, chip, rating, mentions, file upload, field |
| **Dates and pickers** | calendar, date picker, date range picker, time picker, date-time picker, wheel picker, ruler picker, dial picker, color picker |
| **Lists and content** | card, list tile, list section, section header, separator, table, data table, board, tree, timeline, description list, media, thumbnail, avatar, tag, badge, disclosure, accordion |
| **Chats and live content** | message bubble, followed list, animated rows, arriving text, code block, sound bars, work mark, swap, counter |
| **Scrolling and moving** | scroll area, split view, carousel, reorderable list, swipe actions, refresh indicator |
| **Overlays** | dialog, alert, bottom sheet, side sheet, action sheet, menu, context menu, popover, hover card, tooltip, image viewer, tour |
| **Feedback** | toast, banner, progress bar, progress ring, meter, skeleton, empty state, status view |
| **Charts** | line, area, bar, scatter and pie chart, heatmap, sparkline, gauge, stat |

Most of their behavior comes from [ui_core](https://pub.dev/packages/ui_core). So they
do what people know: Tab, arrow keys and Escape, a long press, a swipe, a screen reader,
a language that goes from right to left, and letters twice as large.

## Make it yours

### One component

The `style` of a component is always for the component itself, and every other part has
its own:

```dart
StyledSwitch(
  value: isDark,
  onChanged: (isDark) => setState(() => this.isDark = isDark),
  style: const Style(
    color: Color(0xFFFDE68A),
    selected: Style(color: Color(0xFF1E1B4B)),
  ),
  thumbStyle: const Style(
    color: Color(0xFFF59E0B),
    selected: Style(color: Color(0xFFE0E7FF)),
  ),
)
```

A `Style` has colors, gradients, shapes, borders, shadows, sizes, texts and more, and
other styles for its states: `hovered`, `focused`, `pressed`, `selected`, `error`,
`disabled` and so on. It comes from
[animated_styled_widget](https://pub.dev/packages/animated_styled_widget), which has
[a list of everything in it](https://github.com/KevinVan720/animated_styled_widget#all-properties).

### The whole app

A theme starts with a few values that every component uses:

```dart
const theme = StyledThemeData(
  accentColor: Color(0xFF4F46E5),
  cornerRadius: 12,
);
```

| | |
| --- | --- |
| `accentColor` | What is filled, switched on or chosen |
| `onAccentColor` | The texts and marks on that. Without it, whatever can be read |
| `pageColor`, `textStyle` | The pages and their texts |
| `surfaceColor` | What is in front of a page, such as a menu |
| `errorColor`, `warningColor`, `successColor`, `infoColor` | What a `StyledTone` stands for |
| `chartColors` | The series of a chart, in this order |
| `cornerRadius` | Buttons, fields, cards, menus and dialogs. Smaller parts have less of it |
| `density` | How much space there is in everything |
| `motion` | How everything moves |
| `popupsMorph` | Whether menus, dialogs and sheets grow out of what somebody presses to open them |
| `glyphs` | The icons that components draw themselves, such as the arrow of a select |

It can also have styles. Four of them are for everything of one kind, and all others for
one part of one component:

```dart
const line = BorderSide(color: Color(0xFF111111), width: 2.5);
const drop = [BoxShadow(color: Color(0xFF111111), offset: Offset(4, 4))];

const printed = StyledThemeData(
  accentColor: Color(0xFFFFE04A),
  cornerRadius: 0,
  // What somebody types or chooses in, what is around the content of a page (such as
  // cards, lists, tables, a calendar), what opens in front of it, and all titles.
  fields: Style(side: line),
  boxes: Style(side: line, shadows: drop),
  popups: Style(side: line, shadows: drop),
  titles: Style(textStyle: TextStyle(fontWeight: FontWeight.w900)),
  // The buttons are pushed down onto their shadows.
  button: Style(
    side: line,
    shadows: drop,
    pressed: Style(offset: Offset(4, 4), shadows: []),
  ),
  switchTrack: Style(shape: RoundedRectangleBorder()),
  switchThumb: Style(color: Color(0xFF111111), shape: RoundedRectangleBorder()),
);
```

The styles go on top of each other: first the one for a kind, such as `fields`, then the
one for a part, such as `searchField`, and at last the `style` of the widget. Each only
needs what is different from the one before.

A `StyledApp` takes a `theme`, and a `darkTheme` with what is different in the dark.
Both can change at any time. For a part of the app, put a `StyledTheme` around it: that
goes on top of the one around it, so it only needs what is different. With
`inherit: false` it starts afresh, for example to show another look in the middle of
yours.

### A look to start from

Here is one page in seven looks, and the third one again in the dark. Only the theme is
different:

<img src="https://raw.githubusercontent.com/KevinVan720/animated_styled_ui/main/screenshots/looks.webp" width="840" alt="A music player in seven looks: plain black and white, indigo, pink with round buttons, soft with violet gradients, printed with thick black lines, cut out of green paper, and drawn by hand. The covers of its songs are a flower, a square, a moon and a heart.">

They are in the [example app](https://github.com/KevinVan720/animated_styled_ui/tree/main/example/lib/looks),
as code to copy: Plain, Round, Bloom, Soft, Print, Cut and Sketch. Each of them works in
any color, in the light and in the dark. A theme can also be saved, with `toJson` and
`StyledThemeData.fromJson`.

### What you don't have to think about

What you leave out fits what you set:

- **Texts and marks can be read on any color.** On a yellow button, the text is black,
  and on a blue one, white. If you give a text a color, it keeps it.
- **Your accent color can be read, too.** In a link, it gets a little darker on a light
  page, and a little lighter on a dark one. In a card with that color, a filled button
  has the color of the texts there.
- **States show on any color.** Under a mouse, everything gets a little darker or
  lighter. What is chosen, wrong, disabled or has the focus still looks like that, until
  you give it a style for it.
- **What belongs to a color goes with it.** If your theme makes blue buttons turn green
  under a mouse, a button that you make red doesn't.
- **What opens looks like its page.** Menus, dialogs and messages have the theme of the
  page that they belong to.
- **Every list has the scrollbar of your theme** on a computer. In a `StyledApp`, that
  is also true for a plain `ListView`.

## How everything moves

Every part moves from one style to the next as its `motion` says. This also works for
shapes, so a mark can turn into a star:

```dart
StyledCheckbox(
  value: isFavorite,
  onChanged: (isFavorite) => setState(() => this.isFavorite = isFavorite),
  label: const Text('Favorite'),
  markStyle: const Style(
    color: Color(0xFFF59E0B),
    width: 14,
    height: 14,
    shape: CircleBorder(),
    selected: Style(
      shape: StarShapeBorder(corners: 5),
      motion: StyleMotion.spring(bounce: 0.6),
    ),
  ),
)
```

What opens has a `hidden` style that says where it comes from. This also works for
pages, with `page` in the theme:

```dart
showStyledDialog(
  context: context,
  style: const Style(
    hidden: Style(offset: Offset(0, 80), turns: -0.02, opacity: 0),
    motion: StyleMotion.spring(bounce: 0.3),
  ),
  builder: (context) => const Text('Hello'),
);
```

If somebody has asked their device for less motion, all of this only fades for a tenth of
a second, thumbs are at their new place at once, and nothing bounces. Without any
animations, everything changes at once.

### Buttons that turn into what they open

A menu can open beside its button, or the button itself turns into it: its shape, its
color and its shadow grow into those of the menu, and back again. A floating button
always does that:

```dart
StyledMenuButton.floating(
  icon: const Icon(Icons.add),
  semanticLabel: 'New',
  items: [
    StyledMenuItem(label: 'Note', onPressed: addNote),
    StyledMenuItem(label: 'Photo', onPressed: addPhoto),
  ],
)
```

`StyledPopover.floating` is the same for any other content, such as a small form. All
other menu buttons and popovers do it with `morphs: true`.

So do dialogs, sheets and pages. They grow out of whatever somebody has just pressed,
such as a button, a card, a row of a list or an item of a menu, and go back into it when
they close:

```dart
StyledCard(
  onPressed: () => Navigator.push(
    context,
    StyledPageRoute(morphs: true, builder: (context) => const TripPage()),
  ),
  child: const Text('Lisbon'),
)
```

You don't have to say what that was, so nothing needs a key or a tag. On an iPhone, a
finger can also push the page back into its card.

With `popupsMorph` in the theme, all menus, popovers, dialogs and sheets do this. Each
page has to say so for itself.

<img src="https://raw.githubusercontent.com/KevinVan720/animated_styled_ui/main/screenshots/morphs.webp" width="560" alt="Two phones. On one, a row with a project grows into its page and goes back into the row. Then a plus sign turns into a menu, and a small magnifying glass into a search. On the other one, an envelope opens and becomes a letter, and the seal of the letter turns into a dialog with four stickers. The one that somebody picks ends up on the envelope.">

### Shapes

Any shape can turn into any other one, even if it is still on the way to a third one:

<img src="https://raw.githubusercontent.com/KevinVan720/animated_styled_ui/main/screenshots/shapes.webp" width="840" alt="A page of small scenes in motion. A sun turns into a cloud, a raindrop, a bolt and a moon. A round button grows into its menu, and a seed into a flower. A ticket is paid for with a slider, and torn at its edge. A postcard opens out of a hexagon until it is as large as the window, flowers open into cards, and one box turns from a song into a road sign, a message, a seal and a timer.">

All of this is in the [example app](https://github.com/KevinVan720/animated_styled_ui/tree/main/example/lib/scenes),
as code to copy. The shapes come from [morphable_shape](https://pub.dev/packages/morphable_shape),
and you can also make your own. In a `StyledContainer`, keyframes go through several of
them: over time, while somebody scrolls, or when something happens.

```dart
const StyledContainer(
  style: Style(width: 48, height: 48, color: Color(0xFFBE185D)),
  animations: [
    Keyframes(
      [
        Style(shape: CircleBorder()),
        Style(shape: StarShapeBorder(corners: 8, insetFraction: 0.25)),
        Style(shape: PolygonShapeBorder(sides: 6), turns: 0.5),
        Style(shape: CircleBorder(), turns: 1),
      ],
      timeline: StyleTimeline.repeat(Duration(seconds: 4)),
    ),
  ],
)
```

### Your own drawings

What a style can't describe, a `StylePainter` can draw. It is told how selected, hovered
or pressed something is right now, from 0 to 1, so it moves with everything else:

```dart
class Underline extends StylePainter {
  const Underline();

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    super.paintOver(canvas, box);
    final Size(:width, :height) = box.size;
    canvas.drawRect(
      Rect.fromLTWH(0, height - 2, width * box.hovered, 2),
      Paint()..color = const Color(0xFF4F46E5),
    );
  }
}

const underlined = StyledThemeData(secondaryButton: Style(painter: Underline()));
```

The look "Sketch" draws all of its lines like that.

## How to

### Pages and navigation

`StyledAppShell` shows the same destinations at the bottom of a phone, in a rail on a
tablet, and in a list at the side of a large window:

```dart
StyledAppShell.branches(
  destinations: const [
    StyledDestination(label: 'Library', icon: Icon(libraryIcon)),
    StyledDestination(label: 'Settings', icon: Icon(settingsIcon)),
  ],
  selectedIndex: page,
  onDestinationSelected: (page) => setState(() => this.page = page),
  branches: [
    (context) => const LibraryPage(),
    (context) => const SettingsPage(),
  ],
)
```

Each part keeps its pages, and what somebody has done there. If a router does that for
you, use `StyledAppShell` with a `body`.

A destination can have a `badge` with what is new there. The `action` is a button for
what people do most, and a `StyledShellAction.menu` turns into a menu with several of
those.

`Navigator.push` with a `StyledPageRoute` opens a page over the others. For a router,
there is `StyledPage`. With `morphs: true`, both grow out of the card or the row that
somebody has pressed.

### Ask something

```dart
final isSure = await showStyledAlert(
  context: context,
  title: 'Delete this photo?',
  message: 'You cannot undo this.',
  actions: const [
    StyledAlertAction(label: 'Cancel', value: false),
    StyledAlertAction(label: 'Delete', value: true, isDestructiveAction: true),
  ],
);
```

`showStyledDialog`, `showStyledBottomSheet` and `showStyledSideSheet` are for your own
content. `Navigator.pop(context, value)` closes them, as in Flutter.

On a phone, a sheet is at the bottom, close to a thumb. In a window that is at least 600
wide, it is in the middle, like a dialog. `dialogFrom` is that width, and with null, a
sheet is always at the bottom.

For a step that should never happen by accident, there is something to slide, too:

```dart
StyledSlideToConfirm(
  label: r'Slide to pay $48',
  doneLabel: r'Paid $48',
  onConfirm: () => shop.pay(order),
)
```

It shows that the payment goes on, and then that it is done. If there is an error, the
thumb goes back, and somebody can try it again. A `StyledHoldToConfirm` is a button to
hold for the same.

### Say something

```dart
showStyledToast(
  context: context,
  message: 'The photo is gone.',
  tone: StyledTone.success,
  actionLabel: 'Undo',
  onAction: restore,
);
```

The message stays above the keyboard and above a navigation bar. Without a mouse, the F6
key goes to it and back. If a large window has a list and beside it what is open, a
`StyledToaster` around each of them keeps their messages there.

### Chats

A `StyledFollowEnd` keeps a list at its newest message. If somebody scrolls up, it stays
where they are, and has a button that brings them back. `StyledAnimatedRows` makes room
for each message, and in a `StyledArrivingText`, the words of an answer fade in as they
arrive:

```dart
StyledFollowEnd(
  controller: scroll,
  child: SingleChildScrollView(
    controller: scroll,
    child: StyledAnimatedRows(
      items: messages,
      spacing: 12,
      itemBuilder: (context, message) => StyledMessageBubble(
        text: message.text,
        outgoing: message.isMine,
        child: StyledArrivingText(message.text, done: message.isComplete),
      ),
    ),
  ),
)
```

With a `keepInView`, a new question always goes to the end, and stays at the top while a
long answer comes in below it.

Around the field for a new message, a `StyledMentions` opens a list of people after an
"@", or one of things to do after a "/". With a `suggestion`, a `StyledTextField` also
shows how the text could go on, and the tab key takes that.

<img src="https://raw.githubusercontent.com/KevinVan720/animated_styled_ui/main/screenshots/chat.webp" width="800" alt="A chat with somebody who cuts shapes out of paper. The steps of her work get check marks, and a sheet of paper turns into a star. Its corners get rounder, and new lines light up in its code. Then the whole chat gets another look, a plus sign grows into a menu of shapes, and the star turns into a flower.">

This chat is in the [example app](https://github.com/KevinVan720/animated_styled_ui/tree/main/example/lib/chat).
It also has voice messages.

### Forms

A `StyledTextField`, a `StyledPasswordField` and a `StyledOtpField` have a `validator`
and work in Flutter's own `Form`. A `RawForm` also gives the focus to the first field
that is wrong, and tells a screen reader about it:

```dart
RawForm(
  key: form, // A GlobalKey<RawFormState>
  onSubmitted: signUp,
  child: Column(
    children: [
      StyledTextField(
        labelText: 'Email',
        hintText: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
        validator: (email) => email!.contains('@') ? null : 'It needs an @.',
        onSaved: (email) => this.email = email,
      ),
      StyledButton(
        onPressed: () => form.currentState!.submit(),
        child: const Text('Sign up'),
      ),
    ],
  ),
)
```

Anything else goes into a `RawFormField`, or into a `FormField` of Flutter. A
`StyledSelect` and the fields for numbers and dates can show the `errorText` themselves.
Around a control that can't, put a `StyledField`. The form can only give it the focus if
both have the same `focusNode`:

```dart
RawFormField<bool>(
  focusNode: terms, // A FocusNode
  initialValue: false,
  validator: (isAccepted) => isAccepted! ? null : 'Please accept the terms.',
  builder: (field) => StyledField(
    errorText: field.errorText,
    child: StyledCheckbox(
      focusNode: terms,
      value: field.value,
      onChanged: field.didChange,
      label: const Text('I accept the terms'),
    ),
  ),
)
```

### Pictures

A `StyledThumbnail` is a small picture that opens in front of the whole app:

```dart
final photos = [
  for (final photo in trip.photos)
    RawViewerImage(NetworkImage(photo.url), title: photo.name),
];

Wrap(
  spacing: 8,
  runSpacing: 8,
  children: [
    for (final (index, _) in photos.indexed)
      StyledThumbnail(images: photos, index: index),
  ],
)
```

The small one can have any shape, a frame and a shadow, and all of that opens into the
large one. There, somebody can go to the next one and look closer. At the end, the
picture goes back to its place on the page.

### Boards and tables

A `StyledBoard` has cards in columns, such as the tasks of a team:

```dart
StyledBoard<Task>(
  columns: [
    for (final step in Step.values)
      RawBoardColumn(id: step, label: step.name, items: tasks[step]!),
  ],
  labelOf: (task) => task.name,
  itemBuilder: (context, task) => Text(task.name),
  onMove: (move) => setState(() {
    tasks[move.from.column]!.removeAt(move.from.index);
    tasks[move.to.column]!.insert(move.to.index, move.item);
  }),
)
```

A `StyledDataTable` sorts its rows, selects some of them and has pages. With a
`detailBuilder`, a row can open and show more than its cells.

### Charts

```dart
StyledBarChart(
  semanticLabel: 'Hours of this week',
  labels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
  series: const [
    StyledChartSeries(label: 'Work', values: [6.5, 7, 4, 8, 5.5]),
    StyledChartSeries(label: 'Meetings', values: [1.5, 1, 3, 0.5, 2]),
  ],
)
```

If the numbers change, the bars move there. The first series has the accent color of the
app, and the next ones have colors that everybody can tell apart. Whoever can't read a
chart gets a table with the same numbers.

## In an app that you have already

The components need nothing around them. In a `MaterialApp`, a `CupertinoApp` or a
`WidgetsApp`, you can use them beside the widgets that you have. To give all of them a
theme, put a `StyledHost` into the `builder` of the app:

```dart
MaterialApp(
  builder: (context, child) => StyledHost(theme: theme, child: child!),
  home: const HomePage(),
)
```

If you only want a few of them on a page that looks as it does now, a `StyledTheme`
around them is enough.

## Good to know

- **Any icons fit.** This package only has the few that its components draw themselves.
  Use those of Flutter, or a package such as
  [lucide_icons_flutter](https://pub.dev/packages/lucide_icons_flutter).
- **Icons need a name.** A button with only an icon has nothing that a screen reader
  could say, so it needs a `semanticLabel`. In a `StyledIconButton`, in a
  `StyledButton.floating` and in the `.icon` variants of `StyledMenuButton` and
  `StyledPopover`, that is also its tooltip. Around anything else, put a
  `StyledTooltip`.
- **Fingers get enough space.** On a phone, everything can be tapped in an area of at
  least 40 pixels, even if it looks smaller. For the 48 of Android's guidelines, put a
  `RawTapTargetScope` with `RawTapTargets.material` around your app, and for the 44 of
  iOS, one with `RawTapTargets.cupertino`.
- **Languages.** A few words come from the components, such as "Next page" and what a
  screen reader says. They are there in 30 languages. A `StyledApp` only needs its
  `supportedLocales`, for example `RawWidgetsLocalizations.supportedLocales`. In another
  app, also add `...RawWidgetsLocalizations.delegates` to its `localizationsDelegates`,
  beside those of Flutter.
- **Imports.** The library also has the styles and shapes of animated_styled_widget, and
  those names of ui_core that you need for the components.
- **Something is missing?** Give any `Raw…` widget of ui_core a look with a
  [StyledContainer](https://pub.dev/packages/animated_styled_widget). That is what the
  components here do, see
  [how they are built](https://github.com/KevinVan720/animated_styled_ui/blob/main/CONTRIBUTING.md).

## Moving from animated_styled_widget 0.5

The components of that package are here now, with fewer parameters. Instead of
`hoveredStyle`, `pressedStyle`, `trackSelectedStyle` and so on, there is one `style`
with `hovered`, `pressed` and `selected` in it.

| Version 0.5 | Here |
| --- | --- |
| `StyledButton` | `StyledButton` |
| `StyledToggleable` | `StyledToggle` |
| `StyledCheckbox`, `StyledSwitch`, `StyledSlider` | The same |
| `StyledRadio` | `StyledRadioGroup`, which only needs its `options`. With `StyledRadioGroup.custom`, the `StyledRadio`s can be anywhere in it |
| `StyledToggleButtons` | `StyledSegmentedButton`, or `StyledToggleGroup` for several at once |
| `StyledPopupMenuButton` | `StyledMenuButton` |
| `StyledNavigationBar` | `StyledNavigationBar` |

What has changed in the styles is in the
[README of animated_styled_widget](https://github.com/KevinVan720/animated_styled_widget#moving-from-version-05).

## Platforms and requirements

Flutter 3.47 or later, on Android, iOS, web, macOS, Windows and Linux. It depends on
animated_styled_widget and ui_core.

## License

MIT, see [LICENSE](https://github.com/KevinVan720/animated_styled_ui/blob/main/LICENSE).
