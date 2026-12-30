---
name: animated-styled-ui-screens
description: >-
  Builds, changes, restyles and checks Flutter screens with the animated_styled_ui package: which component to use for what, their exact names and parameters, how a page is put together for a phone and a computer, how one theme gives the whole app a look of its own, and how styles, shapes and pages move into each other. Use it whenever a Flutter app depends on animated_styled_ui or imports package:animated_styled_ui/animated_styled_ui.dart and any screen, form, list, settings page, dialog, sheet, menu, chart, chat, dashboard, navigation, theme or animation is to be made, changed or reviewed.
metadata:
  install-from: package
---

# Screens with animated_styled_ui

This is a design system without a look of its own. Every component works as it is, and one theme gives all of them the
look of the app. So a page is mostly components without a `style`. Whatever changes, such as a state, a size, a shape or
the whole theme, moves there by itself.

## The order of work

1. **Set up** the app once, with its theme (below).
2. **List what the page has**, part by part, before you write any code. Find the component for each of them in
   [references/parts.md](references/parts.md), and then read its file in `references/parts/`. It has all parameters of
   this version, and an example. Don't write any name from memory, also not for a component that you add later.
3. **Build the frame**: the main parts of the app, then the page with its title and the one thing that people do most
   there.
4. **Fill it**, at first for a phone that is 360 wide. Connect every control to real state. Also show what is there
   while a list is empty, while something loads, and when that has failed.
5. **Widen it** to 1440: what was below each other can be side by side, and no line gets longer than people can read.
6. **Give it its look** in the theme, with [references/look.md](references/look.md).
7. **Check it** with the list at the end. Fix what isn't right, and go through the list again until all of it is.

## Set up

```sh
flutter pub add animated_styled_ui lucide_icons_flutter
```

It needs Flutter 3.47 or later. Any other icons are fine, too.

```dart
void main() => runApp(const TravelApp());

class TravelApp extends StatelessWidget {
  const TravelApp({super.key});

  @override
  Widget build(BuildContext context) => const StyledApp(
    title: 'Travel',
    debugShowCheckedModeBanner: false,
    theme: theme,
    darkTheme: darkTheme,
    home: ExpensesPage(),
  );
}

/// The look of the whole app.
const theme = StyledThemeData(
  accentColor: Color(0xFF0F766E),
  pageColor: Color(0xFFF5F7F6),
  surfaceColor: Color(0xFFFFFFFF),
  textStyle: TextStyle(color: Color(0xFF17201F)),
  cornerRadius: 10,
);

/// Only what is different in the dark.
const darkTheme = StyledThemeData(
  accentColor: Color(0xFF5EEAD4),
  pageColor: Color(0xFF101514),
  surfaceColor: Color(0xFF1B2221),
  textStyle: TextStyle(color: Color(0xFFE7EEEC)),
);
```

- **Imports:** a page needs `package:animated_styled_ui/animated_styled_ui.dart` and `package:flutter/widgets.dart`. The
  first one also has the styles, the shapes, and everything that you need of ui_core. So an app never imports `ui_core`,
  `animated_styled_widget` or `morphable_shape` itself.
- **`StyledApp` is the whole app.** It is light or dark like the device, and knows the words of the components in 30
  languages. Put the languages of the app into its `supportedLocales`.
- **With a router**, use `StyledApp.router`, and a `StyledPage` for each page.
- **In a new app**, nothing stays of what `flutter create` has made for Material: see
  [references/app.md](references/app.md).
- **In an app that has a `MaterialApp`** or a `CupertinoApp`, leave that as it is, and put a `StyledHost` with the
  `theme` and the `darkTheme` into its `builder`. All components work there, too.
- **Icons** are just `Icon(LucideIcons.plus)`, from `package:lucide_icons_flutter/lucide_icons.dart`. A component gives
  them their size and their color.

## A page

Copy [assets/app_page.dart](assets/app_page.dart) into the `lib` folder of the app. Its `AppPage` is the frame of every
page, so all of them have the same edges:

- **`title` and `actions`** are in the bar at the top. The `child` scrolls below it. It is as wide as the window, but
  not wider than `maxWidth`.
- **`aside`** is beside the `child` in a wide window. In a narrow one, or if the letters are large, it is above it.
- **`floatingButton`** is for the one thing that people do most on a list.
- **`footer`** stays at the bottom, also above the keyboard, such as a button to save.

Then a page. This one has a list and some numbers, for a phone and for a computer. `Expense`, `days` and `euros` are
from that app:

```dart
class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  var expenses = const [
    Expense('Train to Porto', 64, day: 0),
    Expense('Dinner for four', 92.5, day: 1, isShared: true),
    Expense('Museum of tiles', 18, day: 2),
  ];

  Future<void> _add() async {
    // The button turns into the sheet, and the sheet back into the button.
    final expense = await showStyledBottomSheet<Expense>(
      context: context,
      title: 'New expense',
      morphs: true,
      builder: (context) => const ExpenseForm(),
    );
    if (expense == null || !mounted) return;
    setState(() => expenses = [...expenses, expense]);
  }

  void _delete(Expense expense) {
    final index = expenses.indexOf(expense);
    setState(() => expenses = [...expenses]..removeAt(index));
    showStyledToast(
      context: context,
      message: '“${expense.name}” is gone.',
      actionLabel: 'Undo',
      onAction: () {
        if (!mounted) return;
        final place = min(index, expenses.length);
        setState(() => expenses = [...expenses]..insert(place, expense));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = StyledSwap(
      value: expenses.isEmpty,
      builder: (context, isEmpty) => isEmpty
          ? StyledEmptyState(
              icon: const Icon(LucideIcons.receiptText),
              title: 'No expenses yet',
              message: 'What you pay for on this trip appears here.',
              actions: [
                StyledButton(
                  onPressed: _add,
                  child: const Text('Add an expense'),
                ),
              ],
            )
          : StyledListSection(
              children: [
                for (final expense in expenses)
                  StyledListTile(
                    key: ValueKey(expense), // So that it opens and closes.
                    title: Text(expense.name),
                    subtitle: Text(
                      '${days[expense.day]}${expense.isShared ? ', shared' : ''}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        Text(euros(expense.amount)),
                        StyledMenuButton.icon(
                          semanticLabel: 'More about ${expense.name}',
                          items: [
                            StyledMenuItem(
                              label: 'Delete',
                              icon: const Icon(LucideIcons.trash2),
                              isDestructiveAction: true,
                              onPressed: () => _delete(expense),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
    double sumOf(Iterable<Expense> some) =>
        some.fold(0, (sum, expense) => sum + expense.amount);
    final figures = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        StyledStat(
          labelText: 'Spent so far',
          valueText: euros(sumOf(expenses)),
          detailText: 'of €600',
        ),
        StyledCard(
          child: StyledBarChart(
            semanticLabel: 'Expenses of each day',
            labels: days.values.toList(),
            series: [
              StyledChartSeries(
                label: 'Euros',
                values: [
                  for (final day in days.keys)
                    sumOf(expenses.where((expense) => expense.day == day)),
                ],
              ),
            ],
            valueFormat: const RawChartValueFormat(prefix: '€'),
            height: 180,
          ),
        ),
      ],
    );
    return AppPage(
      title: 'Porto',
      floatingButton: StyledButton.floating(
        onPressed: _add,
        icon: const Icon(LucideIcons.plus),
        semanticLabel: 'New expense',
      ),
      aside: figures,
      child: list,
    );
  }
}
```

- **There is no `style` in it.** All of the look is in the theme.
- **`morphs: true`** lets the sheet grow out of the button that somebody has pressed, and go back into it. In a wide
  window, the sheet is in the middle, like a dialog.
- **Every row has a key.** So a new one opens and one that is gone closes, right where it is.
- **`StyledSwap`** turns the list into something else, and back. Without it, one would just replace the other.
- **Nothing is lost by accident.** What somebody deletes can come back for as long as the message is there.

The `ExpenseForm` in the sheet is in [references/form.md](references/form.md), with everything else about forms.

**Several main parts** of an app are in one shell, which is its `home`. It is a bar at the bottom of a phone, a rail
from a width of 600 on, and a drawer from 1200 on. Every part keeps its pages, and how far somebody has scrolled there:

```dart
int part = 0;

@override
Widget build(BuildContext context) => StyledAppShell.branches(
  destinations: const [
    StyledDestination(icon: Icon(LucideIcons.wallet), label: 'Expenses'),
    StyledDestination(icon: Icon(LucideIcons.mapPin), label: 'Places'),
  ],
  selectedIndex: part,
  onDestinationSelected: (part) => setState(() => this.part = part),
  branches: [
    (context) => const ExpensesPage(),
    (context) => const PlacesPage(),
  ],
);
```

**Any other page** opens with `Navigator.push(context, StyledPageRoute(builder: …))`. With `morphs: true`, it grows out
of the card or the row that somebody has pressed. How pages share what they show is in
[references/app.md](references/app.md), along with dates and numbers in the language of the device.

## Which component

| You need | Use | Not |
| --- | --- | --- |
| The 2 to 5 main parts of an app | `StyledAppShell.branches` | a `StyledTabBar`, or a bar and a drawer put together by hand |
| The parts of one page | `StyledTabBar` | `StyledSegmentedButton` |
| A list beside what is chosen in it, on a computer | `StyledSplitView` | two pages |
| One of 2 to 5 short values that change what is shown, such as day and week | `StyledSegmentedButton` | `StyledTabBar` |
| The most important thing to do on a page | one `StyledButton`, or a `StyledButton.floating` on a list | several filled buttons |
| Anything else to do there | `StyledButton.secondary`, `StyledButton.plain`, `StyledIconButton` | another filled button |
| Several new things to add | `StyledMenuButton.floating` | several floating buttons |
| A few actions that belong together | `StyledButtonGroup`, `StyledToolbar` | buttons with gaps between them |
| What somebody can do with one item | `StyledMenuButton.icon`, also with a `StyledContextMenu` for a right click, or `StyledSwipeActions` for a finger | a row of buttons on every item |
| Something to look for in a list | `StyledSearchField` | `StyledTextField` |
| One of a few options in a form that are worth reading | `StyledRadioGroup` | `StyledSelect`, which hides them |
| One of about 5 to 15 options | `StyledSelect` | `StyledMenuButton`, which keeps no value |
| One of many options, or one from a server | `StyledCombobox` | `StyledSelect` |
| Several options | `StyledCheckboxGroup`, or `StyledMultiSelect` if there are many | a column of switches |
| A setting that changes something at once | `StyledSwitch` at the end of a `StyledListTile` | `StyledCheckbox` |
| A yes or no that is sent with a form | `StyledCheckbox` | `StyledSwitch` |
| A filter that is on or off | some `StyledChip`s in a `StyledChipGroup` | `StyledTabBar` |
| An amount | `StyledNumberField`, or a `StyledSlider` if it doesn't have to be exact | `StyledTextField` |
| A year, a zip code or a phone number | `StyledTextField` with a `keyboardType`, and `inputFormatters` for what it takes | `StyledNumberField`, which turns 2026 into 2,026 |
| A day, a time or a period | `StyledDatePicker`, `StyledTimePicker`, `StyledDateTimePicker`, `StyledDateRangePicker` | `StyledTextField` |
| Files | `StyledFileUpload` | a button that opens a dialog |
| Items of one kind, below each other | some `StyledListTile`s in a `StyledListSection` | a `StyledCard` for each |
| Hundreds of them | a `ListView.builder` with a `StyledListTile` for each | `StyledListSection`, which builds all at once |
| Items that somebody can sort | a `StyledSelect` above a `StyledListSection`, whose rows move to their new places, or a `StyledDataTable` | a list that is suddenly another one |
| Items that somebody can put into an order of their own | `StyledReorderableList` | arrows to press |
| Items in other items, such as folders | `StyledTree` | lists in lists |
| Questions, or details that few people need | `StyledAccordion`, `StyledDisclosure` | a long page |
| A person | `StyledAvatar` | a picture in a circle of your own |
| Pictures | `StyledThumbnail`, which opens them with `showStyledImageViewer`, and `StyledCarousel` | an `Image` that somebody taps |
| One thing with its own content | `StyledCard` | a card in a card |
| The facts about one thing | `StyledDescriptionList` | `StyledTable` |
| The same facts about many things | `StyledTable`, or `StyledDataTable` to sort, select and turn pages | texts with spaces between them |
| An important number | `StyledStat` | a large text in a card |
| A number that changes while somebody looks at it | `StyledCounter` | a `Text` that jumps |
| An answer before something goes on, such as "Delete?" | `showStyledAlert` | a sheet or a toast |
| One of several things to do, on a phone | `showStyledActionSheet` | a dialog with many buttons |
| A step that may never happen by accident | `StyledSlideToConfirm`, `StyledHoldToConfirm` | a normal button |
| A short task or a form in front of the page | `showStyledBottomSheet` | a new page |
| Filters or details beside the page | `showStyledSideSheet` | a dialog |
| One control or a few words at a button | `StyledPopover` | a dialog |
| What an icon means | the tooltip that a `StyledIconButton` has already, or a `StyledTooltip` | a text below it |
| "Saved", or "Deleted" with an "Undo" | `showStyledToast` | a dialog |
| Something that is true for a while, such as being offline | `StyledBanner` | a toast |
| What is wrong in a field | its `validator` or its `errorText` | a toast |
| A list with nothing in it | `StyledEmptyState` with the first thing to do | empty space |
| A page that loads, or couldn't | `StyledStatusView` | a `StyledProgressRing` alone |
| A part of a page that loads | `StyledSkeleton`, as large as what comes | empty space |
| How far something is | `StyledProgressBar` | `StyledMeter` |
| How much of a limit is used | `StyledMeter`, `StyledGauge` | `StyledProgressBar` |
| A button that is still sending something | its `busy` | a `StyledProgressRing` in the button, or no `onPressed` |
| How a task or an upload stands | `StyledWorkMark`, also in a `StyledTimeline` | a `StyledProgressRing` in each row |
| A state in a word, such as "Paid" | `StyledTag` with a `tone` | a colored text |
| How many new things there are | `StyledBadge` | `StyledTag` |
| Values over time | `StyledLineChart`, `StyledAreaChart` | 30 bars |
| Amounts to compare | `StyledBarChart` | `StyledPieChart` |
| Shares of a whole, up to 6 of them | `StyledPieChart` | more slices than that |
| A trend in a row of a list | `StyledSparkline` | `StyledLineChart` |
| A chat | `StyledMessageBubble`s in a `StyledFollowEnd`, and a `StyledArrivingText` for words that come in pieces | scrolling by hand |
| Rows of your own that come and go | `StyledAnimatedRows` | rows that jump |
| Something that turns into something else in its place | `StyledSwap` | `AnimatedSwitcher` |
| Cards that move from one column to another | `StyledBoard` | drag and drop by hand |
| Everything that an app can do, by its name | `showStyledCommandPalette`, and a `StyledCommandShortcut` for its keys | a menu with 30 items |
| A box that isn't here | `StyledContainer` with a `Style` | `Container`, `AnimatedContainer` |

All components are in [references/parts.md](references/parts.md). If one isn't there, the package doesn't have it. Then
build it from those that exist, or from a `StyledContainer`.

## On every page

- **Width.** The `maxWidth` of the frame is 1120 for several parts, and 640 for a list, a form or a text. Nothing is
  wide only because the window is.
- **Distances.** 4 to 8 inside of one thing, 12 to 16 between things, 24 to 32 between the sections of a page. The bar
  of a page has 16 at its edges, so everything else has, too.
- **What comes and goes**, such as a `StyledBanner`, has its distance as its own margin, and not from the `spacing` of a
  `Column`. That would stay there without it.
- **Side by side**, a field, a select and a button already have the same height. In a `Row`, a field needs an
  `Expanded`.
- **A row of a list** has something small at its end: a number, a switch or a menu. A `StyledTag` is better in its
  `subtitle`, because there is little space on a phone, and with large letters even less.
- **The edges of a phone.** A `StyledScaffold` keeps its body away from the clock and the keyboard, and the end of a
  list also from the home bar and the floating button. A `ListView` with a `padding` of its own doesn't know about that
  any more, so put a `Padding` into the list instead. A button that is always at the bottom belongs into the `footer`.
- **Reading direction.** Use `EdgeInsetsDirectional`, `AlignmentDirectional` and `PositionedDirectional` for everything
  that has a start and an end.
- **Names.** Whatever has only an icon needs a `semanticLabel`. So do charts and pictures.
- **Colors that say something** in the content, such as that of a project, go into the `style` of the component as they
  are. The component makes sure that everybody can read what is on them.

## What makes a page look right

Each rule has something to check.

1. **The look is in the theme.** A `style` on a page is only for its content, such as the color of a project or the
   width of a column. *Check: no `style` is there twice. If it is, it belongs into the theme.*
2. **Only one filled button.** All others are `.secondary` or `.plain`, and what deletes something is `.destructive`.
   *Check: nowhere can you see two filled buttons at once.*
3. **One kind of corners.** All boxes, fields and buttons have the same one, from 6 to 14 pixels in most apps. A shape
   that is different is for one thing that should stand out, not for a tab here and a row there. *Check: no corner looks
   as if it came from another app.*
4. **One accent color** on a calm page, for what is filled, switched on or chosen. All other colors come from a
   `StyledTone`, and always with a word. *Check: every color on the page means something.*
5. **A box only where it helps.** A list, a table, a number and a calendar have one already. *Check: no box is in
   another box, besides a chart in a card.*
6. **Numbers line up**, at the end of a row or in a numeric column, with the same number of decimals. *Check: go down
   the end of each list.*
7. **Few sizes of texts.** The components have their own. For the rest, there is one kind of title and one kind of quiet
   text, see [references/look.md](references/look.md). *Check: no `fontSize` on a page.*
8. **Every motion has a reason.** What opens grows out of what somebody has pressed, and what changes shows how. *Check:
   nothing moves while nothing happens, besides what loads or plays.*
9. **Short words, as people say them.** "New expense", not "NEW EXPENSE" or "Create New Expense Entry". A button says
   what it does, such as "Delete", and not "OK". An error says what to do. *Check: read all of them aloud.*

## Motion and shapes

Change the state, and everything moves there by itself, also if it is still on the way to something else. So there is
nothing to write for the motion of a component.

- **What opens** grows out of what somebody has pressed with `morphs: true`: menus, popovers, dialogs, sheets and pages.
  With `popupsMorph: true` in the theme, all of them besides pages do that.
- **What changes in its place** is in a `StyledSwap`, a `StyledCounter`, a `StyledAnimatedRows` or a
  `StyledArrivingText`.
- **A box of your own** is a `StyledContainer`. Give it another `Style`, and its size, color, shadow and shape move
  there. Any shape can turn into any other one, such as a circle into a star. With `Keyframes`, it does something on top
  of that: it shakes, comes in while somebody scrolls, or follows a song.

How that works is in [references/look.md](references/look.md).

## Never

- No Material and no Cupertino in a `StyledApp`: no `Scaffold`, `Card`, `ListTile`, `Icons`, `Colors` or `showDialog`.
- No copy of a component that exists: no `GestureDetector` around a box as a button, a chip or a card. The component
  also brings the keyboard, the screen reader, all states and enough space for a finger.
- No `AnimatedContainer`, `AnimatedOpacity`, `AnimatedSwitcher`, `Hero` or `AnimationController` for what a `Style` can
  do, and no `MouseRegion` to see whether a mouse is there. That is `Style.hovered`.
- No class of your own called `Style`, `Keyframes`, `Page`, `Action`, `Title` or `Category`. These names exist already.
- No empty function in an `onPressed`. If something can't be done yet, it is null, so everybody sees that.

## Check until all of it is right

Run this, and look at the pictures that the test draws:

```sh
dart format lib test
flutter analyze
grep -rnE "material\.dart|cupertino\.dart|material_ui|cupertino_ui|package:ui_core" lib
grep -rnE "Animated(Container|Opacity|Switcher)|AnimationController|Hero\(|GestureDetector|MouseRegion" lib
grep -rnE "Color\(0x|Color\.from|BoxShadow|Gradient\(|fontSize:|fontWeight:" lib
flutter test test/screens_test.dart
```

For the test, copy [assets/screens_test.dart](assets/screens_test.dart) into the `test` folder of the app, and put in
its screens and its themes. It draws each of them at 360 and 1440 wide, light and dark, in both reading directions, with
letters at 100 % and 200 %, and once at 800. It fails if there is too little space for something, and puts the pictures
into `build/screens/`. Its `steps` do something before a picture, such as opening a sheet, a menu or the errors of a
form. It also prints where the tab key goes.

- [ ] `flutter analyze` finds nothing.
- [ ] The first two searches find nothing. (In an app with a `MaterialApp`, that is only true for the new pages.)
- [ ] The third one only finds the theme, the title and the quiet text of the app, and colors of its content.
- [ ] The test passes for every page, also for an empty one, and for what is in each sheet and each dialog.
- [ ] Light and dark: every text and every icon can be read.
- [ ] 200 %: no text is cut off, and nothing is on top of something else.
- [ ] Right to left: rows, icons and distances are the other way round.
- [ ] 1440 wide: no field, no row and no button is as wide as the window.
- [ ] Keyboard: the tab key gets to every control in the order that people read. The enter key or the space bar uses it,
      and the escape key closes what is in front of a page.
- [ ] All nine rules above, each with its own check.

At the end, tell the user what you have built, which data is made up, and what on this list isn't right yet.
