# The theme

## `StyledTheme`

Gives all components below it a look.

```dart
StyledTheme(
  data: const StyledThemeData(
    accentColor: Color(0xFF4F46E5),
    button: Style(shape: StadiumBorder()),
  ),
  child: page,
)
```

A theme in another one only has to say what is different: it goes on top of
the outer one, unless it doesn't `inherit`.

If the `data` changes, for example from a light to a dark look, all
components move to their new styles.

**`StyledTheme(…)`**

- `required StyledThemeData data`: What the components look like.
- `bool inherit = true`: Whether this goes on top of the themes around it. Without them, what the `data` doesn't say is as in an app without a theme. So you can show another look in the middle of yours. The texts are still those of the page around it.
- `required Widget child`: The part of the app that this is about.

- `static StyledThemeData of(BuildContext context)`: All themes around this `context` in one, for widgets of your own:

  ```dart
  final theme = StyledTheme.of(context);
  return Icon(icon, color: theme.accentColor);
  ```

  Everything besides the styles is never null. What no theme has set is what the components use here.
- `static List<StyledThemeData> allOf(BuildContext context)`: All themes around this `context`, from the outermost to the closest one.

## `StyledThemeData`

What the components below a `StyledTheme` look like.

With only a color, everything that is filled or switched on gets it:

```dart
const StyledThemeData(accentColor: Color(0xFF4F46E5))
```

For a whole app, there are also colors for its pages and for what has a
`StyledTone`, a style for its texts, and a density.

With `fields`, `boxes`, `popups` and `titles`, a `Style` is for everything
of that kind:

```dart
const StyledThemeData(
  boxes: Style(shadows: []),
  fields: Style(side: BorderSide(width: 2)),
)
```

Every other `Style` is for one part of a component. The name is that of the
component, or of the component and the part: the `style` of all checkboxes
is `checkbox`, and their `markStyle` is `checkboxMark`.

These styles go on top of the built-in look, the one for a part goes on top
of the one for its kind, and the style of a component goes on top of all of
them. What you leave out fits what you set, so one color is enough:

 * Something that is selected or wrong still looks different, and something
   disabled has an opacity of 0.4. To change how, use `Style.selected`,
   `Style.error` or `Style.disabled`.
 * Something that is hovered, pressed or focused shows that with any color.
   What another style has for that only goes with its own colors, so a red
   button doesn't turn blue under a mouse.
 * Texts, marks and thumbs can be seen on any color, unless you give them
   one of their own.

The sizes below are those of the built-in look, in pixels. A padding of
"16 and 8" is 16 at both sides, and 8 at the top and the bottom.

- `StyledThemeData merge(StyledThemeData? other)`: This theme with `other` on top of it. This is the same as a `StyledTheme` with the `other` one in a `StyledTheme` with this one:

  ```dart
  const light = StyledThemeData(cornerRadius: 12, accentColor: blue);
  final dark = light.merge(const StyledThemeData(pageColor: black));
  ```

- `Map<String, dynamic> toJson()`: The theme as a map that can be encoded as JSON. To read it, use `StyledThemeData.fromJson`. What a `Style.toJson` can't save is left out, such as a painter, and so are the `glyphs`.

### Values

- `Color? accentColor`: The color of everything that is filled or switched on: buttons, marked checkboxes, the fill of a slider and so on. It is also that of links, of plain buttons, and of what is chosen. If a text would be hard to read in it, it gets a little darker there, or lighter on a dark page. On a white page, nobody could read a yellow text, so that has the usual color. In a card or another box with this color, nobody could see it at all. So there, what is filled or switched on has the color of the texts. The same is true for the colors of a `StyledTone`. Without one, it is the color of the texts around the component.
- `Color? onAccentColor`: The color of texts and marks on the `accentColor`. Without one, they are white, or black on a light color. It belongs to the accent color of the same theme, so a theme inside of this one with another accent color starts without it.
- `Color? pageColor`: The color of the pages in a `StyledHost` or a `StyledScaffold`. Without one, it is the `surfaceColor`.
- `Color? surfaceColor`: The color of everything that is in front of the page, such as menus, dialogs and cards. Without one, it is white. If the text around a component is light, the page must be dark, so it is a dark gray.
- `Color? infoColor`: The colors of what has a `StyledTone`: blue, green, amber and red if nothing else is given. The last one is also the color of every error.
- `Color? successColor`: The colors of what has a `StyledTone`: blue, green, amber and red if nothing else is given. The last one is also the color of every error.
- `Color? warningColor`: The colors of what has a `StyledTone`: blue, green, amber and red if nothing else is given. The last one is also the color of every error.
- `Color? errorColor`: The colors of what has a `StyledTone`: blue, green, amber and red if nothing else is given. The last one is also the color of every error.
- `List<Color>? chartColors`: The colors of the series in a chart, one after the other. Without any, the first one is the `accentColor`, and the seven after it are easy to tell apart, also for somebody who sees some colors less well.
- `double? cornerRadius`: How round the corners of buttons and fields are, 8 pixels if nothing else is given. With `double.infinity`, they are as round as possible. The box of a checkbox and the items of a menu get a little less, and menus, dialogs, sheets and messages a little more. What has round ends keeps them: radio buttons, switches, sliders and progress bars. For those, use a `Style.shape`.
- `TextStyle? textStyle`: The style of the texts in a `StyledHost` or a `StyledScaffold`. Its color says whether that is a light or a dark page.
- `RawDensity? density`: How much space the built-in looks take. With `RawDensity.compact`, buttons, fields and rows get lower. For a finger, they stay high enough. What a style says about a size stays as it is, and so does the space at the edges of a page: with a padding of 16, its content is right below the title of a `StyledAppBar`.
- `bool? popupsMorph`: Whether the button of a menu or a popover turns into that, instead of having it beside it. And whether dialogs and sheets grow out of what somebody has pressed to open them. Each of them can also say that for itself, such as with `StyledMenuButton.morphs`. Otherwise, only a floating button does so. Pages have `StyledPageRoute.morphs`.
- `RawGlyphs? glyphs`: Other icons for some of the roles that components draw by themselves, such as the arrow of a select. See `StyledGlyph`. These can't be saved with `toJson`.
- `StyleMotion? motion`: How everything moves that has no `Style.motion` of its own. Without one, a component answers within a fifth of a second.

### Kinds

- `Style? fields`: What all fields have in common, such as their border. `textField`, `select`, `searchField` and `otpSlot` go on top of this.
- `Style? boxes`: What all boxes on a page have in common. `card`, `listSection`, `table`, `stat`, `calendar`, `uploadFile` and `boardItem` go on top of this.
- `Style? popups`: What everything has in common that floats above a page. `menu`, `popover`, `hoverCard`, `dialog`, `commandPalette`, `tour` and `chartReadout` go on top of this. Sheets don't, because they are at an edge of the screen. So they need another shape.
- `Style? titles`: What all titles have in common, such as a font of their own. `appBarTitle`, `sectionHeader`, `dialogTitle`, `calendarTitle`, `disclosureTitle`, `emptyStateTitle`, `bannerTitle`, `tourTitle`, `boardHeader` and `imageViewerTitle` go on top of this. A title of your own can have the same font, and move to another look like all others:

  ```dart
  StyledContainer(
    style: const Style(
      textStyle: TextStyle(fontSize: 28),
    ).merge(StyledTheme.of(context).titles),
    child: const Text('Good morning'),
  )
  ```

### Buttons

- `Style? button`: The look of a `StyledButton`, of both parts of a `StyledSplitButton`, and of the button that opens a menu or a popover. It is at least 40 high, with a padding of 16 and 8.
- `Style? secondaryButton`: The look of a `StyledButton.secondary`, which is also in alerts and in short messages. It has the shape, the size and the font of a `button`, so this is mostly about its colors.
- `Style? plainButton`: The look of a `StyledButton.plain`. It has the form of a `button`, too.
- `Style? destructiveButton`: The look of a `StyledButton.destructive`, which is also in alerts. It has the form of a `button`, too, and usually the `errorColor`.
- `Style? floatingButton`: The look of a `StyledButton.floating`. It has the shape and the font of a `button`, and a shadow.
- `Style? iconButton`: The look of a `StyledIconButton`. While it is on, it is in the state `WidgetState.selected`.
- `Style? toggle`: The look of a `StyledToggle`. It has the size of a `button`, and a border.
- `Style? toggleGroup`: The look of the box around the buttons of a `StyledToggleGroup`. Each of them is a `toggle`.
- `Style? buttonGroup`: The look of the box around the buttons of a `StyledButtonGroup`. It has the shape of a `button`.
- `Style? buttonGroupItem`: The look of each button in there. It is at least 40 high, with a padding of 16 and 8, or it has the size and the font of a `button`. The lines between them are a `separator`.
- `Style? toolbar`: The look of the box of a `StyledToolbar`, with a padding of 4.
- `Style? link`: The look of a `StyledLink`. It has the font of the texts around it, and a line in the color of its words below them.
- `Style? kbd`: The look of a `StyledKbd`, and of the shortcuts in a menu.
- `Style? slideToConfirm`: The look of the track of a `StyledSlideToConfirm`. It is at least 52 high, with a padding of 4 around the thumb. It has the shape of a `button`, and the color and the border of a `secondaryButton`. The track, its fill and the thumb are in the state `WidgetState.selected` after somebody has confirmed it, and in the state `WidgetState.error` if it has failed.
- `Style? slideToConfirmFill`: The look of the track up to the end of the thumb. It is as high as the track inside of its padding. If nobody can undo it, then it has the color of errors, and only the form of this style.
- `Style? slideToConfirmThumb`: The look of the thumb of a `StyledSlideToConfirm`, 44 wide and as high as the track inside of its padding. It has the shape and the colors of a `button`. If nobody can undo it, then it has the colors of a `destructiveButton`, and only the form of this style.
- `Style? holdToConfirm`: The look of a `StyledHoldToConfirm`, on top of that of a `secondaryButton`. It is in the state `WidgetState.pressed` while somebody holds it, in the state `WidgetState.selected` after that, and in the state `WidgetState.error` if it has failed.
- `Style? holdToConfirmFill`: The look of what fills a `StyledHoldToConfirm` from its start while somebody holds it. It has the colors of a `button`. If nobody can undo it, then it has the colors of a `destructiveButton`, and only the form of this style.

### Choices

- `Style? checkbox`: The look of the box of a `StyledCheckbox`, 20 by 20. If you give it a border, it also has that while it is marked, unless you add another one in `Style.selected`.
- `Style? checkboxMark`: The look of the mark in a `StyledCheckbox`, 12 by 12.
- `Style? checkboxLabel`: The look of the label beside a `StyledCheckbox`. Its padding is the space between the two, which is 10.
- `Style? radio`: The look of the circle of a `StyledRadio`, 20 by 20. For its border, the same goes as for a `checkbox`.
- `Style? radioMark`: The look of the dot in a `StyledRadio`, 8 by 8.
- `Style? radioLabel`: The look of the label beside a `StyledRadio`. Its padding is the space between the two, which is 10.
- `Style? switchTrack`: The look of the track of a `StyledSwitch`, which is its `style`. (Dart doesn't allow the name `switch`.) It is 44 wide and 26 high, with a padding of 3 around the thumb.
- `Style? switchThumb`: The look of the thumb of a `StyledSwitch`, 20 by 20. While it is pressed, it is 25 wide.
- `Style? switchLabel`: The look of the label beside a `StyledSwitch`. Its padding is the space between the two, which is 12.
- `Style? slider`: The look of the track of a `StyledSlider` and a `StyledRangeSlider`, 4 high.
- `Style? sliderFill`: The look of the part of a slider that is chosen. It is as high as the track.
- `Style? sliderThumb`: The look of the thumbs of a slider, 20 by 20.
- `Style? segmentedButton`: The look of the box around the segments of a `StyledSegmentedButton`, with a padding of 3.
- `Style? segment`: The look of each segment. It is at least 34 high, with a padding of 14 and 6.
- `Style? segmentIndicator`: The look of what moves behind the chosen segment. It is as large as that.
- `Style? chip`: The look of a `StyledChip`, also of those in a `StyledMultiSelect`. It is at least 32 high, with a padding of 12 and 5 and a font size of 13.
- `Style? rating`: The look of the box around the stars of a `StyledRating`. Only its ring for the keyboard can be seen.
- `Style? ratingMark`: The look of each star of a `StyledRating`. It is 24 wide and high, and the space between two of them is their margin, which is 2 on each side. What is filled is in the state `WidgetState.selected`.

### Fields

- `Style? textField`: The look of the box of a `StyledTextField`, and of all other fields that have no style of their own, such as those for a date. It is at least 40 high, with a padding of 12 and 8.
- `Style? select`: The look of a `StyledSelect` while it is closed. It has the size of a `textField`, and its list is a `menu`.
- `Style? searchField`: The look of a `StyledSearchField`. It has the size of a `textField`.
- `Style? otpSlot`: The look of the box around each digit of a `StyledOtpField`. It is 40 wide and at least 48 high, with a font size of 20. The space between two of them is their margin, which is 4 on each side. The one for the next digit is in the state `WidgetState.focused`, and those with a digit are `WidgetState.selected`.
- `Style? fieldLabel`: The look of the label above a field, with a font size of 13. Its padding is the space between the two, which is 6.
- `Style? fieldHint`: The look of the hint in an empty field.
- `Style? fieldHelper`: The look of the text below a field, which is a help or an error, with a font size of 12.5. For an error, it is in the state `WidgetState.error`.
- `Style? fieldAddOn`: The look of a text beside what somebody types, such as "kg". Its padding is the space between the two, which is 6.
- `Style? mention`: The look of what somebody has mentioned in a field, with a `StyledMentions` around it: the box behind the words, and their font.
- `Style? innerButton`: The look of the small buttons in a field, a chip or a message: those that clear it, open it, or show a password. They are at least 26 by 26, with a padding of 4 and a font size of 13. Icons are 1.3 times as large. In the tags of a `StyledMultiSelect`, they are smaller.
- `Style? dropZone`: The look of the box of a `StyledFileUpload`, with a padding of 20. While a file is over it, it is in the state `WidgetState.dragged`. The gaps in its border come from a `DashedBorder`.
- `Style? uploadFile`: The look of the row of each file below it. It is at least 44 high, with a padding of 12 and 8, and a margin of 8 above it. If something is wrong with the file, it is in the state `WidgetState.error`.

### Pickers

- `Style? calendar`: The look of the box around a `StyledCalendar`, with a padding of 12. In front of the page, the box is a `popover` instead.
- `Style? calendarTitle`: The look of the name of the month, with a font size of 15.
- `Style? calendarWeekday`: The look of the names of the days of the week, with a font size of 12 and a padding of 0 and 4.
- `Style? calendarDay`: The look of each day. It is 36 by 36, or larger if the texts are large. The chosen one is in the state `WidgetState.selected`.
- `Style? calendarRange`: The look of what connects the first and the last day of a range. It is as high as a day.
- `Style? dateSegment`: The look of the day, the month, the year, the hour and so on in a field for a date or a time, with a padding of 3 and 2. The one that somebody types is in the state `WidgetState.focused`.
- `Style? wheelPicker`: The look of the box around a `StyledWheelPicker`, with a padding of 4. Without a color, nobody sees it.
- `Style? wheelItem`: The look of each option of a wheel. It is at least 36 high, with letters of size 16. The one in the middle is in the state `WidgetState.selected`.
- `Style? wheelIndicator`: The look of what is behind the option in the middle, and as large as that.
- `Style? rulerPicker`: The look of the box around a `StyledRulerPicker`, with a padding of 4 above and below the ruler. Without a color, nobody sees it.
- `Style? rulerTick`: The look of each line of a ruler: 2 wide and 12 high. The longer ones are in the state `WidgetState.selected`, and 24 high. The space at their sides says how far away the next line is, usually 4. The space above and below them is the same.
- `Style? rulerLabel`: The look of the numbers at the longer lines, with letters of size 13.
- `Style? rulerIndicator`: The look of the mark in the middle of a ruler, 3 wide and 32 high.
- `Style? dialTrack`: The look of a `StyledDialPicker`: a part of a ring, 180 wide and 180 high. Its `Style.color` is the one of the ring, and the width of its `Style.side` is how thick that is, usually 11. The `Style.textStyle` is the one of the number in the middle.
- `Style? dialFill`: The look of the ring up to the value.
- `Style? dialThumb`: The look of what a finger moves along the ring, usually 24 by 24.
- `Style? dialTick`: The look of each line inside of the ring: 2 wide, 4 high and 5 below the ring. The longer ones are in the state `WidgetState.selected`, and 8 high. The space at their sides says how close they can be to each other.
- `Style? colorArea`: The look of the area of a `StyledColorPicker`, where a finger chooses how light and how strong a color is. It is 160 high, and its `Style.padding` keeps the thumb away from the edges.
- `Style? colorTrack`: The look of the tracks below it, for the hue and the opacity. They are 12 high.
- `Style? colorThumb`: The look of what a finger moves in both, usually 20 by 20. Without a `Style.color`, it has the color that it is on.
- `Style? colorSwatch`: The look of each color that can be chosen with a tap, usually 32 by 32. The check mark in the chosen one has the color of its `Style.textStyle`.

### Pages

- `Style? page`: The look of a whole page, in a `StyledHost`, a `StyledScaffold` and a `StyledPageRoute`. Its `Style.hidden` says how a new page opens. Its color is the `pageColor`, and its texts have the `textStyle`.
- `Style? appBar`: The look of a `StyledAppBar`, which is at least 56 pixels high, with a `Style.padding` of 8. While something has scrolled below it, it is in the state `WidgetState.scrolledUnder`. Its color goes on behind the notch of a phone. With a `Style.margin`, it floats below that.
- `Style? appBarTitle`: The look of the title in it, with a size of 17. In a large bar, that is 28 at the top of the page. Its `Style.selfAlignment` can put it in the middle.
- `Style? tabBar`: The look of the box around the tabs of a `StyledTabBar`.
- `Style? tab`: The look of each tab. It is at least 44 high, with a padding of 14 and 8.
- `Style? tabIndicator`: The look of what moves along with the chosen tab, a line of 2.5.
- `Style? navigationBar`: The look of a `StyledNavigationBar`, also in a `StyledAppShell`, with a padding of 6.
- `Style? navigationRail`: The look of a `StyledNavigationRail`, also in a `StyledAppShell`, with a padding of 6.
- `Style? navigationDrawer`: The look of a `StyledNavigationDrawer`, also in a `StyledAppShell`. It is 256 wide, with a padding of 8.
- `Style? navigationItem`: The look of each item of these three. In a bar, it is at least 52 high, with a padding of 2 and 5, and in a rail, that is 6 and 5. In a drawer, it is at least 40 high, with a padding of 12 and 8.
- `Style? navigationIndicator`: The look of what moves behind the chosen item. It is as large as that.
- `Style? crumb`: The look of each part of a `StyledBreadcrumb`, with a padding of 6 and 4. The page that is open is in the state `WidgetState.selected`.
- `Style? pageButton`: The look of each button of a `StyledPagination`. It is at least 36 by 36, with a padding of 4. The open page is in the state `WidgetState.selected`.
- `Style? pageDot`: The look of each of the `StyledPageDots`, which is 8 by 8. That of the open page is in the state `WidgetState.selected`, and 20 wide.
- `Style? stepMark`: The look of the circle of each step of a `StyledStepProgress`, which is 28 by 28. A step that is done is in the state `WidgetState.selected`, and the current one in the state `WidgetState.focused`.
- `Style? stepLabel`: The look of the name of each step. It is in the same states as the circle.
- `Style? stepLine`: The look of the line between two steps. In a row, it is 2 high, and in a column, it is 2 wide. If the step before it is done, it is in the state `WidgetState.selected`.
- `Style? menuBar`: The look of a `StyledMenuBar`.
- `Style? menuBarItem`: The look of the name of each menu in it. It is at least 32 high, with a padding of 12 and 6. The menus themselves are a `menu`.

### Containers

- `Style? card`: The look of a `StyledCard`, with a padding of 16. A card that is chosen is in the state `WidgetState.selected`. Then, it has a border in the `accentColor` that is a little thicker than the one that you give it, unless you add another one in `Style.selected`.
- `Style? listTile`: The look of a `StyledListTile`. It is at least 48 high, with a padding of 12 and 8.
- `Style? listTileSubtitle`: The look of the second text of a tile, and of a text at its end, with a font size of 12.5.
- `Style? listSection`: The look of the box around the tiles of a `StyledListSection`.
- `Style? sectionHeader`: The look of a `StyledSectionHeader`, of the text above a `StyledListSection`, and of the titles in a `StyledNavigationDrawer`. The font size is 14, with a space of 8 below. In a drawer, it is 12.5, with a padding of 12 at the sides, 20 above and 6 below.
- `Style? sectionFooter`: The look of the text below a `StyledListSection`, with a font size of 12.5. There is a space of 8 above.
- `Style? accordion`: The look of the box around a `StyledAccordion`.
- `Style? disclosure`: The look of the box around the title and the content of a `StyledDisclosure`, also in a `StyledAccordion`. While it is open, this and the title are in the state `WidgetState.selected`.
- `Style? disclosureTitle`: The look of the titles. They are at least 48 high, with a padding of 12 and 8.
- `Style? disclosureBody`: The look of what is below an open title. It has a padding of 12, and 16 at the bottom.
- `Style? table`: The look of the box around a `StyledTable` or a `StyledDataTable`.
- `Style? tableHeader`: The look of the row with the names of the columns. It is at least 40 high, with a padding of 12 at its sides. If somebody can sort by a column, its styles for `WidgetState.hovered`, `WidgetState.focused` and `WidgetState.pressed` are for the name of that one. The column that the rows are sorted by is in the state `WidgetState.selected`.
- `Style? tableRow`: The look of every other row. It is at least 44 high, with a padding of 12 and 8. The line below it belongs to its `Style.shape`.
- `Style? separator`: The look of a `StyledSeparator`, and of the lines in a menu and in a `StyledListSection`. They have a height of 1. This is for a horizontal line. For a vertical one, it is turned: its `Style.height` is how wide that is.
- `Style? scrollbar`: The look of the track of the scrollbar of a `StyledScrollArea`, 12 wide. If the area has the focus, its line is around all of that.
- `Style? scrollbarThumb`: The look of what moves in it. It is 6 wide, and 8 under a mouse, with a margin of 2 and 3. On a computer, everything else that scrolls in a `StyledApp` also has a scrollbar. That one takes its color, shape, width and margin from here.
- `Style? splitHandle`: The look of what somebody moves between the two parts of a `StyledSplitView`. It is a line that is 1 wide, and 3 under a mouse. If the parts are below each other, this is how high it is.
- `Style? reorderableItem`: The look of each item of a `StyledReorderableList`, behind what the app puts there. While somebody moves it, it is in the state `WidgetState.dragged`. Its `Style.margin` is the space between the items.
- `Style? boardColumn`: The look of each column of a `StyledBoard`, with a padding of 8, 2, 8 and 8 around the cards. Its `Style.margin` is the space between the columns, and there are 6 on each side. While somebody holds a card over it, it is in the state `WidgetState.dragged`.
- `Style? boardHeader`: The look of the name of each column in there, with a font size of 14.
- `Style? boardItem`: The look of each card in there, with a padding of 12. While somebody moves it, it is in the state `WidgetState.dragged`. Its `Style.margin` is the space between the cards, with 4 above and below each of them.
- `Style? boardSlot`: The look of the place where a card would go.
- `Style? swipeAction`: The look of the buttons behind a row with `StyledSwipeActions`. Each of them is at least 72 wide, with 4 around it, and 8 at both sides of its text. Its `Style.motion` is also how the row opens and closes, and its `Style.hidden` is what it looks like before somebody starts to swipe.
- `Style? treeItem`: The look of each item of a `StyledTree`. It is as high as one in a menu: at least 36, and 40 on a phone, with a padding of 8 and 6. What is in a branch has more at its start. Its `Style.motion` is also how a branch opens and closes.
- `Style? timelineMark`: The look of the dot at each entry of a `StyledTimeline`. It has a size of 10, or of 28 with an icon in it.
- `Style? timelineLine`: The look of the line that connects them. It is 2 wide.
- `Style? timelineTime`: The look of the time of an entry, with a font size of 12.5.
- `Style? messageBubble`: The look of a `StyledMessageBubble`, with a padding of 12 and 8. A message of the person who uses the app is in the state `WidgetState.selected`. If it could not be sent, it is also in the state `WidgetState.error`.
- `Style? messageNote`: The look of the name above a message, and of the time and the status below it, with a font size of 12. It has the same states as the message.
- `Style? followEnd`: The look of the button of a `StyledFollowEnd`. It has the colors, the font and the shape of a `secondaryButton`, but another size, and nobody can see the list through it. If the theme has no shape for it, it is round. It is at least 36 by 36, with a padding of 8. Its margin of 12 is how far it is from the edges of the list. Its `Style.hidden` is how it comes and goes, and its `Style.motion` is also how the list gets to its end.
- `Style? animatedRow`: The look of the box around each row of `StyledAnimatedRows`. Without a style, there is nothing to see of it, and it has no space around the row. Its `Style.hidden` is what a row looks like before it comes, and when it has gone. Its `Style.motion` is also how its place opens and closes, and how a row moves to another place.
- `Style? soundBars`: The look of the box around the bars of `StyledSoundBars`. It is 32 high, and a finger can also touch it a little above and below. Its `Style.motion` is also how the bars get to another place of the sound.
- `Style? soundBar`: The look of each of these bars. It is 3 wide, with a margin of 1 at both sides. Its height is how loud it is there, or at least its `Style.minHeight`. A `Style.selfAlignment` says whether all of them are in the middle, at the bottom or at the top. What somebody has already heard or recorded is in the state `WidgetState.selected`.
- `Style? workMark`: The look of a `StyledWorkMark`, which is 20 by 20. A part of its `Style.side` runs around it while somebody works. Its signs have the color of its `Style.textStyle`. If the work is done, it is in the state `WidgetState.selected`, if it has failed, in the state `WidgetState.error`, and while it has to wait, in the state `WidgetState.disabled`.
- `Style? swap`: The look of what a `StyledSwap` shows. Its `Style.hidden` is what something new looks like before it comes. The old one goes to the other side.
- `Style? counter`: The look of a `StyledCounter`. Its `Style.hidden` is what a digit looks like before it comes, if the number goes up. If it goes down, the digits come from the other side.
- `Style? arrivingText`: The look of a `StyledArrivingText`. Its `Style.hidden` is what new words look like before they come. The opacity, the offsets, the scale, the turns, the color of the text and the box behind it count there.
- `Style? arrivingCursor`: The look of the dot at the end of such a text, while more of it is to come. It is half as large as the letters: 7 by 7 with a font size of 14.
- `Style? codeBlock`: The look of a `StyledCodeBlock`, with a padding of 12 and a font size of 13. Its `Style.textStyle` is that of the code. While the keyboard scrolls long lines, it is in the state `WidgetState.focused`.
- `Style? codeLabel`: The look of the text above the code, with a font size of 12.5.
- `Style? codeLine`: The look of each line, and of the box behind it, which goes from one side of the block to the other. One that a change adds is in the state `WidgetState.selected`, and one that it takes away in the state `WidgetState.error`.
- `Style? avatar`: The look of a `StyledAvatar`. In a `StyledAvatarGroup`, there is also a border of 2 around each one. The letters have a size that goes with that of the avatar, unless there is a font size here.
- `Style? badge`: The look of a `StyledBadge`. It is at least 18 wide and high, with a padding of 5 and 2, and a font size of 11. Without a number, it is a dot of 8. Then its size doesn't come from here.
- `Style? tag`: The look of a `StyledTag`. It is at least 22 high, with a padding of 8 and 2, and a font size of 12. This is also the look of what is chosen in a `StyledMultiSelect`. There, it is at least 24 high, with a font size of 13. The one that a key would remove is in the state `WidgetState.focused`.
- `Style? media`: The look of the box around the picture of a `StyledMedia`. Its color can be seen until the picture has loaded.
- `Style? mediaCaption`: The look of the text below it, with a font size of 12.5. There is a space of 8 above.
- `Style? thumbnail`: The look of a `StyledThumbnail`. It is 96 by 96, unless it is in something that says how large it has to be. In the viewer, its shape opens into the whole picture.
- `Style? imageViewer`: The look of what is behind the pictures of `showStyledImageViewer`. It has the color of the page.
- `Style? imageViewerBar`: The look of the bars above and below them, with a padding of 8. The upper one is at least 56 high. If a picture is so large that it is behind them, they are in the state `WidgetState.scrolledUnder`.
- `Style? imageViewerTitle`: The look of the name of a picture in the upper bar, with a font size of 14.
- `Style? imageViewerItem`: The look of each small picture in the lower bar. It is 36 by 40, with a space of 2 at both sides. The one that somebody sees is in the state `WidgetState.selected`, and 52 wide.
- `Style? emptyState`: The look of a `StyledEmptyState` and a `StyledStatusView`. It is at most 400 wide, with a padding of 24. For something that went wrong, it is in the state `WidgetState.error`.
- `Style? emptyStateTitle`: The look of the title in there, with a font size of 16.
- `Style? descriptionTerm`: The look of each name in a `StyledDescriptionList`.
- `Style? description`: The look of what belongs to it.

### What opens

- `Style? menu`: The look of the box around the items of a menu, or around the options of a select, a combobox or a multi-select, with a padding of 4. If there are many, a `Style.maxHeight` keeps it small.
- `Style? menuItem`: The look of each of these items. It is at least 36 high, and 40 on a phone, with a padding of 8 and 6.
- `Style? popover`: The look of what a `StyledPopover` opens, with a padding of 16. In a field for a date or a time, it is 12.
- `Style? hoverCard`: The look of what a `StyledHoverCard` shows under a mouse. It is at most 280 wide, with a padding of 16.
- `Style? tooltip`: The look of a `StyledTooltip`. It is at most 260 wide, with a padding of 10 and 6, and a font size of 13.
- `Style? dialog`: The look of a dialog, and of a sheet in the middle of a wide window. It has a padding of 24, and is at least 24 away from the edges of the screen. A dialog is 280 to 440 wide, a sheet up to 560.
- `Style? dialogTitle`: The look of the title of an alert, of any other dialog, and of a sheet, with a font size of 18.
- `Style? sheet`: The look of a sheet that comes from the bottom of the screen. It is at most 640 wide, with a padding of 24, and 8 at the top.
- `Style? sheetHandle`: The look of what a finger pulls at the top of a sheet, 36 wide and 4 high. In the middle of a wide window, there is none.
- `Style? sideSheet`: The look of a sheet that comes from the side of the screen. It is 360 wide, with a padding of 24.
- `Style? actionSheet`: The look of the box around the actions of an action sheet, with a padding of 12. It is at most 480 wide on a phone, and 360 in a wide window.
- `Style? actionSheetItem`: The look of each action in there. It is at least 48 high, with a padding of 16 and 10.
- `Style? commandPalette`: The look of a command palette, with a padding of 4. It is at most 560 wide and 440 high. What it finds is a `menuItem`.
- `Style? commandField`: The look of the field in there. It is at least 44 high, with a padding of 8.
- `Style? commandGroup`: The look of the title of each group in there, and of the one above the list of a `StyledMentions`, with a font size of 12.
- `Style? tour`: The look of the card of a `StyledTour`. It is at most 320 wide, with a padding of 16.
- `Style? tourTitle`: The look of the title in there, with a font size of 16.
- `Style? toast`: The look of a short message. It is at least 48 high and at most 480 wide, with a padding of 16 and 8.

### What says how it goes

- `Style? banner`: The look of a `StyledBanner`. The texts in it are 16 away from its edges.
- `Style? bannerTitle`: The look of the title in it.
- `Style? progressBar`: The look of a `StyledProgressBar`, 6 high.
- `Style? progressFill`: The look of the part of it that is done. It is as high as the bar.
- `Style? progressRing`: The look of a `StyledProgressRing`, 40 by 40. The width of its `Style.side`, 4, is how thick the line is, and its `Style.color` is the color of that.
- `Style? progressRingFill`: The look of the part of it that is done.
- `Style? refreshIndicator`: The look of the box around the ring that a `StyledRefreshIndicator` shows, 40 by 40, with 8 around it and 10 around the ring. If it is larger, the ring is, too. Its `Style.motion` is how it comes and goes, and its `Style.hidden` is what it looks like before somebody pulls.
- `Style? skeleton`: The look of a `StyledSkeleton`, or of each line in it. A line is 0.7 times as high as the font size of the text around it.
- `Style? meter`: The look of the track of a `StyledMeter`, 6 high.
- `Style? meterFill`: The look of the part of it that is in use. It is as high as the track. In the red part of the scale, it is in the state `WidgetState.error`.

### Charts

- `Style? chart`: The look of a whole chart, with its legend. Its `Style.motion` is how the lines, bars and slices move if the numbers change, and its `Style.outline` in the state `WidgetState.focused` is around them.
- `Style? chartGrid`: The look of the lines behind the numbers of a chart, 1 thick. This is their `Style.height`, also for those that go up. The line at zero is in the state `WidgetState.selected`, and the one that shows where somebody points at is in the state `WidgetState.hovered`.
- `Style? chartLabel`: The look of the texts at the sides of a chart, in its legend and in its table. They have a font size of 12.
- `Style? chartMark`: What all bars, slices and points of the charts have in common, such as a border around them. Each series has the next one of the `chartColors`, and its own style goes on top of this. Those that somebody points at are in the state `WidgetState.hovered`. Only for that, this can also have a color. A `Style.painter` draws each of them like any other box. With a `Style.hidden`, they grow when a chart appears. Slices and points keep their form, so the `Style.shape` and the `Style.width`, 24, are only those of bars. Lines and areas have no border and no shadows, but the dots on them do. A border is around a point or a dot, and at most 1.5 thick in a legend.
- `Style? chartReadout`: The look of the box with the numbers of the place that somebody points at. It has a padding of 10 and 7, and a font size of 13.
- `Style? heatmapCell`: The look of the cells of a `StyledHeatmap`, with a margin of 1. They are at most 32 high, or as high as the `Style.height`. The color is the one of the highest number, and lower ones are closer to the color of the page. Without one, it is the first one of `chartColors`. With a gradient, they go through its colors. The cell that somebody points at is in the state `WidgetState.hovered`.
- `Style? gaugeTrack`: The look of a `StyledGauge`: a part of a ring, 160 wide and 160 high. Its `Style.color` is the one of the ring, and the width of its `Style.side` is how thick that is, usually 10. The `Style.textStyle` is the one of the number in the middle.
- `Style? gaugeFill`: The look of the ring up to the value. In the red part of the scale, it is in the state `WidgetState.error`.
- `Style? stat`: The look of a `StyledStat`, with a padding of 16.
- `Style? statLabel`: The look of the texts above and below the number, with a font size of 13.
- `Style? statValue`: The look of the number, with a font size of 26, and of the text in the middle of a `StyledPieChart`, with 22.
