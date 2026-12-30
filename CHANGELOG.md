## [1.4.0] - 12/29/2026

- **Sheets in wide windows:** from a width of 600 on, `showStyledBottomSheet` and
  `showStyledActionSheet` open in the middle, like a dialog. The bottom is close to a
  thumb, but not to a mouse, and nothing there needs the whole width of a computer. If a
  window changes while a sheet is open, it moves to its other place. `dialogFrom` is the
  width where that begins. With null, a sheet is always at the bottom, as before.
- **A guide for coding agents** comes with the package. It says which component is for
  what, what each of them can do, how to give an app its own look, and how to check a
  page. `dart run skills@ get --skill animated-styled-ui-screens` puts it into your app.
- **Busy buttons:** while a `StyledButton` or a `StyledIconButton` is `busy`, a line runs
  around in the place of its icon, and nobody can press it a second time. It keeps its
  color and its focus, and a screen reader says that it is working.
- The rows of a `StyledListSection` move to their new places when an app sorts them.
- If there is too little space for the words of a `StyledSegmentedButton`, its segments
  are below each other. Before, a long word went on in the next line.
- If somebody wants less motion, whatever changes is there within a tenth of a second.
  Before, the short fades that are left took as long as everything else.
- The package also exports a few types of Flutter that its parameters need, such as
  `TextInputAction` and `LogicalKeyboardKey`. If a file has imported `services.dart` only
  for them, `dart fix --apply` takes that out.
- **Fixed:**
  - In a card or another box with your accent color, nobody could see what is filled
    with that color, too: buttons, switches, stars and so on. Now all of that has the
    color of the texts there. So has a `StyledProgressRing` in a filled button. The same
    is true for the colors of errors, warnings and so on.
  - Two very short clicks were enough to confirm a `StyledHoldToConfirm`. Now it is empty
    again as soon as somebody lets go of it.
  - On a phone, a finger can also close a small sheet by pulling it down slowly. Only a
    swipe did that before.
  - A small sheet comes in as soon as it opens. For a moment, there was nothing before.
  - The arrow keys work in a menu whose button is in a list in another one, such as in a
    table on a page. There was an error before.
  - If somebody can sort a table by some of its columns, the names of all columns are
    still on one line.
  - While somebody slides a `StyledSlideToConfirm`, no part of its words is there twice.
  - In a browser, the signs of keys, such as ⌘ and ⇧, are there from the start. Before,
    they were empty boxes for a moment.
- This needs ui_core 3.20.

## [1.3.0] - 12/29/2026

- **Dialogs, sheets and pages can grow out of what opens them.** With `morphs: true`, a
  dialog, an alert, a sheet, an action sheet or a command palette comes out of what
  somebody has just pressed, and goes back into it when it closes. That can be a button,
  a card, a row of a list or a table, an item of a menu, and so on. The app doesn't have
  to say what it was.
- `StyledPageRoute` and `StyledPage` can do the same. On an iPhone, a finger can also
  push such a page back into its card.
- If your theme has `popupsMorph`, that is also for dialogs and sheets now, and not only
  for menus and popovers. Any of them opens as before with `morphs: false`.
- **Fixed:**
  - If somebody closes a page while it still opens, it goes back from where it is. It has
    jumped before.
  - In an app that is read from right to left, the texts of a menu that grows out of its
    button stay at their place.
  - A hint that follows something in the button of such a menu, for example its icon,
    stays there while that is open. It has jumped to the corner of the screen before.
  - When somebody goes to another destination of a `StyledAppShell`, the page before
    stays there until the next one has faded in. The screen was empty for a moment
    before.

## [1.2.0] - 12/28/2026

- **What is new, and what can be new:** each destination of an app can have a `badge`. It
  is on the icon in a bar or a rail, at the end of the row in a drawer, and moves there
  if the window gets wider. With `StyledShellAction.menu`, the button of a
  `StyledAppShell` turns into a menu with several things to do.
- Toggles of a `StyledToggleGroup` that don't fit beside each other are in the next line.
- A `StyledMeter` with an empty `valueText` and neither a `labelText` nor a `legend` is
  only a bar, for an app that has its own words around it.
- **Fixed:** an app stopped with "Multiple widgets used the same GlobalKey" if something
  with such a key moved out of a bar, a toolbar or a list, and was somewhere else in the
  same frame.

## [1.1.0] - 12/28/2026

- **Four new components**, so there are 113 now:
  - A `StyledSlideToConfirm` is for a step that should never happen by accident, like a
    payment. Somebody slides its thumb to the end, and sees that it goes on and that it
    is done. A `StyledHoldToConfirm` is a button to hold for the same.
  - `StyledMentions` around a text field opens a list of people after an "@", or one of
    things to do after a "/". Each mention is one piece of the text.
  - A `StyledBoard` has cards in columns, which somebody can move with a mouse, a finger
    or the keyboard.
  - `showStyledImageViewer` shows pictures in front of the whole app, to go through and
    to look closer. With a `StyledThumbnail`, a picture opens out of its place on the
    page and goes back there, also if it has the shape of a star.
- **Rows that open:** with a `detailBuilder`, a row of a `StyledDataTable` can show more
  than its cells.
- **Meters with several parts:** `StyledMeter.parts` shows how much of something each
  part takes, such as the photos on a phone.
- **How a text could go on:** a `StyledTextField` can show a `suggestion` behind the
  cursor, and the tab key takes it.
- **Fixed:**
  - In an app that is read from right to left, the whole page was gone if the app
    changed to its dark theme. This needs animated_styled_widget 1.0.1.
  - The list of a combobox gets shorter in one go now, also if somebody types while it
    still opens.
  - A screen reader doesn't say a tooltip any more that is only the name of its button
    again.
  - If an app only takes days from long ago, a typed year of two digits is one of those,
    too. So 27 can be 1727.
  - If an app changes the commands of a palette that is open, the enter key still does
    the same one. Before, it was the first one again.
  - A carousel that loops stays at its page if other pages come or go.
- This works with ui_core 3.18, which has many fixes of its own.

## [1.0.0] - 12/27/2026

The first stable version:

- **109 components** for a whole app: buttons, forms, dates, navigation, lists, tables,
  dialogs, menus, charts, and what a chat needs. All of them work without any style.
- **They look the way you want.** One color is enough, one style can be for everything of
  a kind, and every part of every component takes a style of its own.
- **Whatever changes, it moves there smoothly,** also from one look to a completely
  different one, and into any shape. A button can turn into its menu.
- **They do what people know** with a finger, a mouse, a keyboard and a screen reader, in
  30 languages, from right to left, and with letters twice as large. Most of that comes
  from [ui_core](https://pub.dev/packages/ui_core).

Nothing has changed since 0.1.0-beta.4, except that it needs animated_styled_widget
1.0.0.

## [0.1.0-beta.4] - 12/27/2026

More fun with shapes, and what a chat needs:

- **A button can turn into its menu.** Its shape, its color and its shadow grow into
  those of the menu, and back again. The new `StyledMenuButton.floating` and
  `StyledPopover.floating` always do that, and all others with `morphs: true`. With
  `popupsMorph` in the theme, it is so in the whole app.
- **Eight new components**, so there are 109 now. They are for what changes while
  somebody looks at it:
  - `StyledFollowEnd` keeps a list at its newest row, until somebody scrolls away.
  - `StyledArrivingText` shows a text that comes in pieces, as from an AI.
  - `StyledCodeBlock` has code with line numbers, changes and a button that copies it.
  - `StyledSoundBars` has the bars of a voice message, or of a recording.
  - `StyledWorkMark` says whether some work waits, goes on, is done or went wrong.
  - `StyledAnimatedRows` has rows that come, go and move over.
  - In a `StyledSwap`, a word or an icon turns into the next one.
  - In a `StyledCounter`, the digits of a number roll to the next one.
- **Faster:** while the whole app fades to another look, such as a dark one, a frame
  takes about half as long or less. Most components were built again in each of them
  before. Now only their texts and boxes are.
- **Fixed:** the keyboard no longer covers the end of a page in a `StyledAppShell`. This
  went wrong with ui_core 3.17.
- **Fixed:** a menu, a popover or a select that opens again while it still closes goes
  on from where it is. Before, it was gone for a moment.
- **Fixed:** while a menu, a popover or a select closes, the page can be used already.
  Before, a quick tap on the next button did nothing.
- **Fixed:** while a menu or a popover closes, it keeps its width. Before, it changed at
  once if the button had another text by then.
- **Fixed:** a key, a badge or a tag in the middle of a text gets larger along with the
  words. Before, it got much too large.
- **Fixed:** with ui_core 3.17.1, the tab key or a slash after a typed number skipped
  the next part of a date.
- **Fixed:** a date field that the app clears stays empty. On a phone, the old date came
  back if somebody had just typed a year of two digits.
- **Fixed:** in a `StyledAvatarGroup`, nobody covers wide letters like "WM" any more.
- **Fixed:** nothing runs backwards if the clock of the device is set back.
- It needs animated_styled_widget 1.0.0-beta.6 and ui_core 3.17.1. That does itself
  now what was a workaround here.

## [0.1.0-beta.3] - 12/27/2026

Tested on an Android phone:

- **Fixed:** a swipe back only closes the menu, the list or the popover that is open.
  Before, it often closed the page along with it, or left the app.
- **Fixed:** the back button, or a swipe back on an iPhone, also closes a list in which
  nothing was found. Before, the page went.

And with TalkBack, the screen reader of Android:

- It says whether something is open, and can open and close it: an accordion, a
  select, a menu button and the branches of a tree.
- Titles are headings for it, so that somebody can go from one to the next one.
- It says when a list has loaded again, where an item is after somebody has moved it,
  and what is in the next step of a tour. If the tour is only around a part of the
  page, the cursor still goes to its card.
- A `StyledContextMenu` around a row with buttons is no longer a stop of its own. If
  you want one, give it a `regionLabel`. Before, that was the `semanticLabel`, which
  is only the name of the menu now.
- **Fixed for every screen reader:** what has moved is read where it is now, such as
  the rows of a table after it has been sorted. Before, they were read in the old
  order. In a browser, that stays as it is if one of them has the focus, because it
  would lose that otherwise.

## [0.1.0-beta.2] - 12/26/2026

Everything that an app needs: 101 components instead of 22, and an app, pages and
a theme to put them in.

- **Actions and marks:** icon buttons, a floating button, button groups, split
  buttons, toolbars, toggle groups, links, chips, tags, badges, avatars and keys.
- **Fields:** for searching, passwords, codes, numbers, choices from a long list,
  ratings and files. All of them can have something before and after the text.
- **Dates and pickers:** a calendar, fields for a date, a time, both or a range,
  and pickers with a wheel, a ruler, a dial and colors.
- **Navigation:** `StyledAppShell` has a bar, a rail or a drawer, whichever fits
  the window. Also app bars, breadcrumbs, pages, steps and menu bars.
- **Content:** cards, rows, sections, tables, data tables, trees, timelines,
  messages, carousels, lists to sort by hand, swipe actions and split views.
- **Over the page:** side sheets, action sheets, hover cards, context menus, a
  command palette, a tour, and banners and toasts with a tone. In a large window,
  a `StyledToaster` keeps toasts beside what they are about.
- **Numbers:** charts with lines, areas, bars, dots and slices, heatmaps, gauges,
  meters and key figures. Each chart also has a table with its numbers.
- `StyledApp` is a whole app without Material or Cupertino, `StyledHost` adds what
  the components need to an app that you have already, and `StyledPage` lets one
  page turn into the next one in any way.
- On a computer, everything that scrolls in a `StyledApp` has a scrollbar in the look
  of the theme. A `StyledScrollBehavior` can change how it scrolls.
- The theme has colors for a page, for good and bad news and for charts, one text
  style for everything, a density and your own icons. With `fields`, `boxes`,
  `popups` and `titles`, one style is enough for everything of a kind. A
  `StyledTheme` with `inherit: false` doesn't take anything from the one around it.
- When a page gets light or dark, everything on it changes at the same time.
  Before, components without colors of their own waited for the texts.
- **Easier to read:** texts on a strong accent are white, and a pale accent gets a
  little darker for texts and lines. If you want another color on the accent, set
  `onAccentColor`.
- **Easier to use:** a button with only an icon shows its name in a tooltip, icons
  beside a text grow with the letters of the device, and the tab key goes through
  one part of a page after the other. The page scrolls to whatever has the focus,
  and the line around that can be seen with any colors and borders.
- **On small phones:** an alert scrolls as a whole if a keyboard leaves it only a
  little space, so that nobody types into a field that they can't see.
- **Fixed:** a menu or a select closes if the app hides its button, for example
  because a command goes to another tab. Before, it stayed on the screen, and
  nothing else in the app could be pressed.
- **Fixed:** a key that stays down presses something only once. Before, enter could
  open a menu and also run its first command.
- **Fixed:** what you put into a button or a select keeps its state when a label for
  screen readers comes or goes, or when somebody chooses the first option.
- **Fixed:** a sheet that is closed while a finger holds it doesn't come back, Page
  Down works while a menu is open above a list, and a progress bar no longer shows
  100% for a number like `0 / 0`. A menu that opens from a title has the letters of
  the page, and not the large ones of the title.

Some names have changed, so that they are the same everywhere:

| Before | Now |
| --- | --- |
| `StyledAccordion(items: [StyledAccordionItem(…)])` | `StyledAccordion(children: [StyledDisclosure(…)])` |
| its `open`, `initiallyOpen` and `onChanged` | `expanded`, `initiallyExpanded` and `onExpansionChanged` |
| `StyledNavigationBar(items: …, index: …, onChanged: …)` | `StyledNavigationBar(destinations: …, selectedIndex: …, onDestinationSelected: …)` |
| the same with `direction: Axis.vertical` | `StyledNavigationRail` |
| `StyledTabBar(index: …)` | `StyledTabBar(selectedIndex: …)` |
| `StyledSegmentedButton.multiple` | `StyledToggleGroup` |
| `StyledMenuItem('Edit')`, `StyledAlertAction('OK')` | `StyledMenuItem(label: 'Edit')`, `StyledAlertAction(label: 'OK')` |
| `isDestructive` | `isDestructiveAction` |
| `isRequired` | `required` |
| `showStyledSheet` | `showStyledBottomSheet` |
| `leading` of `StyledMenuItem` and `showStyledToast` | `icon` |
| `accordionItem`, `accordionTitle` and `accordionBody` in the theme | `disclosure`, `disclosureTitle` and `disclosureBody` |

## [0.1.0-beta.1] - 12/25/2026

The first version: 22 components that only need a style, and a theme for all of
them.

- Buttons, toggles, checkboxes, radio buttons, switches, sliders for one and two
  values, segmented buttons, tabs, a navigation bar, text fields, selects, menus,
  popovers, tooltips, dialogs, alerts, sheets, toasts, an accordion and a progress bar.
- Everything moves smoothly between any two styles, and works with a finger, a
  mouse, a keyboard and a screen reader.
- One color is enough: whatever you leave out fits it.
