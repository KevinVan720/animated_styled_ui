# All components

Find the one that you need, and then read its file. It has everything that you can pass to it, and an example.

## The whole app

- [`StyledApp`](parts/app.md): A whole app in one look. Takes `theme`, `darkTheme`, `brightness`, `navigatorKey`, `home`, `routes`, `initialRoute`, `onGenerateRoute` and 20 more.
- [`StyledAppBar`](parts/app-bar.md): The bar at the top of a page, with its name and with what somebody can do there. Takes `title`, `subtitle`, `leading`, `actions`, `isLarge`, `style`, `titleStyle`.
- [`StyledAppShell`](parts/app-shell.md): The frame of an app, with the ways to its main parts: a bar at the bottom of a phone, a rail along the side of a wider window, and a drawer in a very wide one. Needs `destinations`, `selectedIndex`, `onDestinationSelected`, `body`. Takes `header`, `footer`, `action`, `showNavigation`, `extendBody`, `minWidthForRail`, `minWidthForDrawer`.
- [`StyledShellAction`](parts/app-shell.md): What somebody can do everywhere in an app, beside its main parts in a `StyledAppShell`. Needs `icon`, `label`, `onPressed`. Takes `style`.
- [`StyledHost`](parts/host.md): Everything that is below the pages of an app: its theme, its color and the style of its texts. Needs `child`. Takes `theme`, `darkTheme`, `brightness`.
- [`showStyledImageViewer`](parts/image-viewer.md): Shows some pictures in front of the whole app, one at a time. Needs `context`, `images`. Takes `initialIndex`, `actionsBuilder`, `onIndexChanged`, `style`, `barStyle`, `titleStyle`, `itemStyle`.
- [`StyledPageRoute`](parts/page-route.md): A new page in front of the one that is open. Needs `builder`. Takes `settings`, `fullscreenDialog`, `maintainState`, `allowSnapshotting`, `requestFocus`, `morphs`.
- [`StyledPage`](parts/page-route.md): The same for a `Router`, such as the one of `go_router`. Needs `child`. Takes `name`, `arguments`, `restorationId`, `canPop`, `onPopInvoked`, `fullscreenDialog`, `maintainState`, `morphs`.
- [`StyledScaffold`](parts/scaffold.md): A page of an app. Needs `body`. Takes `appBar`, `footer`, `floatingButton`, `style`.
- [`StyledGlyph`](parts/glyphs.md): One of the icons that the components draw by themselves, such as an arrow or a cross. First `role`, without a name. Takes `size`, `color`, `semanticLabel`.
- [`StyledTheme`](theme.md): Gives all components below it a look. Needs `data`, `child`. Takes `inherit`.
- [`StyledThemeData`](theme.md): What the components below a `StyledTheme` look like. Takes `accentColor`, `onAccentColor`, `pageColor`, `surfaceColor`, `infoColor`, `successColor`, `warningColor`, `errorColor` and 193 more.
- [`StyledTone`](parts/tone.md): What something is about, such as a tag, a banner or a message.

## Actions

- [`StyledButton`](parts/button.md): A button that only needs a style. Needs `onPressed`, `child`. Takes `onLongPress`, `busy`, `style`, `semanticLabel`, `focusNode`, `autofocus`, `icon`.
- [`StyledToggle`](parts/button.md): A button that stays on until somebody taps it again, such as a filter, a favorite, or a card to choose. Several of them can be in a `StyledToggleGroup`. Needs `selected`, `onChanged`, `child`. Takes `style`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledButtonGroup`](parts/button-group.md): A few buttons in one box, for actions that belong together. Needs `items`. Takes `direction`, `style`, `itemStyle`, `separatorStyle`, `semanticLabel`.
- [`StyledButtonGroupItem`](parts/button-group.md): One button of a `StyledButtonGroup`. Needs `onPressed`. Takes `label`, `icon`, `semanticLabel`, `style`.
- [`StyledHoldToConfirm`](parts/hold-to-confirm.md): A button that somebody has to hold until it is full. This is for something that should never happen by accident, such as deleting an account. Needs `label`, `onConfirm`. Takes `workingLabel`, `doneLabel`, `onError`, `duration`, `icon`, `isDestructiveAction`, `style`, `fillStyle` and 2 more.
- [`StyledIconButton`](parts/icon-button.md): A button with only an icon. Needs `icon`, `semanticLabel`, `onPressed`. Takes `onLongPress`, `busy`, `selected`, `showTooltip`, `tooltipPlacement`, `style`, `focusNode`, `autofocus`.
- [`StyledKbd`](parts/kbd.md): A key of a keyboard, such as in a help or beside an item of a menu. First `label`, without a name. Takes `style`.
- [`StyledLink`](parts/link.md): Some words that open something else, such as another page. Needs `onPressed`, `child`. Takes `style`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledSlideToConfirm`](parts/slide-to-confirm.md): A thumb that somebody slides to the end of a track. This is for something that should never happen by accident, such as a payment. Needs `label`, `onConfirm`. Takes `workingLabel`, `doneLabel`, `onError`, `icon`, `isDestructiveAction`, `style`, `fillStyle`, `thumbStyle` and 2 more.
- [`StyledSplitButton`](parts/split-button.md): A button for what most people want, and beside it an arrow that opens a menu with other ways to do that. Needs `onPressed`, `items`, `child`. Takes `placement`, `style`, `menuStyle`, `itemStyle`, `semanticLabel`, `menuSemanticLabel`, `focusNode`, `autofocus` and 1 more.
- [`StyledThumbnail`](parts/thumbnail.md): A small picture that opens large in front of the whole app. Needs `images`, `index`. Takes `child`, `onPressed`, `semanticLabel`, `focusNode`, `autofocus`, `style`.
- [`StyledToggleGroup`](parts/toggle-group.md): A few toggles beside each other, of which any number can be on. Needs `options`, `values`, `onChanged`. Takes `multiple`, `isOptionEnabled`, `direction`, `style`, `toggleStyle`, `semanticLabel`.
- [`StyledToolbar`](parts/toolbar.md): A box for icon buttons and other controls that are about the same thing. Needs `children`. Takes `direction`, `overflowBuilder`, `style`, `semanticLabel`.

## Inputs

- [`StyledCalendar`](parts/calendar.md): The days of a month, to choose one of them. Needs `value`, `onChanged`. Takes `firstDate`, `lastDate`, `months`, `isDateEnabled`, `markOf`, `currentDate`, `initialMonth`, `onMonthChanged` and 6 more.
- [`StyledCheckbox`](parts/checkbox.md): A box that can be checked, with an optional label beside it. Needs `value`, `onChanged`. Takes `label`, `isError`, `style`, `markStyle`, `labelStyle`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledCheckboxGroup`](parts/checkbox-group.md): Several checkboxes that belong together. Needs `options`, `values`, `onChanged`. Takes `isOptionEnabled`, `selectAllLabel`, `direction`, `labelText`, `helperText`, `errorText`, `required`, `checkboxStyle` and 6 more.
- [`StyledChip`](parts/chip.md): A small label that somebody can turn on, or remove. Needs `label`. Takes `icon`, `selected`, `onSelected`, `onDeleted`, `style`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledChipGroup`](parts/chip.md): Some chips beside each other, in as many lines as they need. Needs `children`. Takes `spacing`.
- [`StyledColorPicker`](parts/color-picker.md): Chooses a color, with an area for how strong and how light it is, and a track for its hue. Needs `value`, `onChanged`. Takes `onChangeStart`, `onChangeEnd`, `showAlpha`, `swatches`, `style`, `trackStyle`, `thumbStyle`, `swatchStyle` and 3 more.
- [`StyledCombobox`](parts/combobox.md): A text field with a list of options, which gets shorter while somebody types. Needs `value`, `onChanged`. Takes `options`, `search`, `isOptionEnabled`, `itemBuilder`, `labelText`, `hintText`, `helperText`, `errorText` and 12 more.
- [`StyledDatePicker`](parts/date-picker.md): A field for a date. Needs `value`, `onChanged`. Takes `firstDate`, `lastDate`, `months`, `isDateEnabled`, `markOf`, `currentDate`, `initialMonth`, `labelText` and 16 more.
- [`StyledDateRangePicker`](parts/date-range-picker.md): A field for a first and a last day. Needs `values`, `onChanged`. Takes `firstDate`, `lastDate`, `months`, `isDateEnabled`, `markOf`, `currentDate`, `initialMonth`, `labelText` and 17 more.
- [`StyledDateTimePicker`](parts/date-time-picker.md): A field for a day with a time. Needs `value`, `onChanged`. Takes `firstDate`, `lastDate`, `months`, `isDateEnabled`, `markOf`, `currentDate`, `initialMonth`, `alwaysUse24HourFormat` and 19 more.
- [`StyledDialPicker`](parts/dial-picker.md): Chooses a number by turning a knob, as on a thermostat. Needs `value`, `onChanged`. Takes `onChangeStart`, `onChangeEnd`, `min`, `max`, `step`, `majorEvery`, `labelText`, `valueFormat` and 9 more.
- [`StyledField`](parts/field.md): A label above a control, and a help or an error below it. Needs `child`. Takes `labelText`, `helperText`, `errorText`, `required`, `enabled`, `focusNode`, `labelStyle`, `helperStyle` and 1 more.
- [`StyledFileUpload`](parts/file-upload.md): A box for files, with a button to choose them, and a list of those that are there. Needs `onPressed`, `buttonLabel`. Takes `isDragging`, `files`, `onRemoved`, `labelText`, `hintText`, `helperText`, `errorText`, `required` and 8 more.
- [`StyledUploadFile`](parts/file-upload.md): One of the files in a `StyledFileUpload`. Needs `name`. Takes `bytes`, `detailText`, `progress`, `errorText`, `leading`, `onPressed`.
- [`StyledMultiSelect`](parts/multi-select.md): A text field for more than one option. The chosen ones are in it as tags, each with a cross that removes it. Needs `values`, `onChanged`. Takes `options`, `search`, `onCreate`, `maxValues`, `isOptionEnabled`, `itemBuilder`, `labelText`, `hintText` and 15 more.
- [`StyledNumberField`](parts/number-field.md): A field for a number, with a button for less and one for more. Needs `value`, `onChanged`. Takes `min`, `max`, `step`, `fractionDigits`, `focusNode`, `labelText`, `hintText`, `helperText` and 12 more.
- [`StyledOtpField`](parts/otp-field.md): A field for a code from a message or from another app, with a box for each digit. Takes `length`, `controller`, `focusNode`, `labelText`, `helperText`, `errorText`, `required`, `enabled` and 11 more.
- [`StyledPasswordField`](parts/password-field.md): A field for a password, with a button that shows it. Takes `controller`, `focusNode`, `labelText`, `hintText`, `helperText`, `errorText`, `required`, `isNew` and 17 more.
- [`StyledRadio`](parts/radio.md): One choice of a `StyledRadioGroup`, or of Flutter's own `RadioGroup`. Needs `value`. Takes `enabled`, `label`, `style`, `markStyle`, `labelStyle`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledRadioGroup`](parts/radio.md): Several options of which only one can be chosen. Needs `options`, `value`, `onChanged`. Takes `isOptionEnabled`, `direction`, `labelText`, `helperText`, `errorText`, `required`, `radioStyle`, `markStyle` and 5 more.
- [`StyledRating`](parts/rating.md): A mark on a short scale, such as one to five stars. Needs `value`. Takes `onChanged`, `max`, `allowHalf`, `readOnly`, `style`, `markStyle`, `semanticLabel`, `focusNode` and 1 more.
- [`StyledRulerPicker`](parts/ruler-picker.md): Chooses a number by sliding a scale below a mark, as on a tape measure. This is good for a long range with small steps. Needs `value`, `onChanged`. Takes `onChangeStart`, `onChangeEnd`, `min`, `max`, `step`, `majorEvery`, `valueFormat`, `style` and 6 more.
- [`StyledSearchField`](parts/search-field.md): A field for what somebody looks for. Takes `controller`, `focusNode`, `hintText`, `enabled`, `autofocus`, `onChanged`, `onSubmitted`, `style` and 3 more.
- [`StyledSegmentedButton`](parts/segmented-button.md): A few options beside each other, of which one is chosen. Needs `options`, `value`, `onChanged`. Takes `isOptionEnabled`, `direction`, `style`, `segmentStyle`, `indicatorStyle`, `semanticLabel`.
- [`StyledSelect`](parts/select.md): A field that opens a list of options. Needs `options`, `value`, `onChanged`. Takes `isOptionEnabled`, `itemBuilder`, `labelText`, `hintText`, `helperText`, `errorText`, `required`, `leading` and 9 more.
- [`StyledSlider`](parts/slider.md): Chooses a number by moving a thumb along a track. Needs `value`, `onChanged`. Takes `onChangeStart`, `onChangeEnd`, `min`, `max`, `divisions`, `style`, `fillStyle`, `thumbStyle` and 4 more.
- [`StyledRangeSlider`](parts/slider.md): Chooses where something starts and where it ends, with two thumbs on a track. Needs `values`, `onChanged`. Takes `onChangeStart`, `onChangeEnd`, `min`, `max`, `divisions`, `minGap`, `style`, `fillStyle` and 4 more.
- [`StyledSwitch`](parts/switch.md): Something that is on or off, with an optional label beside it. Needs `value`, `onChanged`. Takes `label`, `style`, `thumbStyle`, `labelStyle`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledTextField`](parts/text-field.md): A field for text, with a label, a hint, and a help or an error. Takes `controller`, `initialValue`, `focusNode`, `labelText`, `hintText`, `suggestion`, `helperText`, `errorText` and 33 more.
- [`StyledTimePicker`](parts/time-picker.md): A field for a time of the day. Needs `value`, `onChanged`. Takes `alwaysUse24HourFormat`, `minuteInterval`, `initialTime`, `labelText`, `helperText`, `errorText`, `required`, `style` and 9 more.
- [`StyledWheelPicker`](parts/wheel-picker.md): Chooses one of some options by turning a wheel. This is good for options that have an order, such as the days of a week. Needs `options`, `value`, `onChanged`. Takes `isOptionEnabled`, `isLooping`, `visibleCount`, `style`, `itemStyle`, `indicatorStyle`, `semanticLabel`, `focusNode` and 1 more.
- [`DashedBorder`](parts/dashed-border.md): Cuts the border of a `Style` into dashes. Takes `dash`, `gap`.
- [`CheckShape`](parts/marks.md): A check mark as a shape, for a `StyledCheckbox` or any other box. Takes `side`.

## Navigation

- [`StyledBoard`](parts/board.md): Columns of cards that somebody can move from one to another, such as the tasks of a team. Needs `columns`, `labelOf`, `itemBuilder`. Takes `onMove`, `canMove`, `keyOf`, `onActivate`, `columnWidth`, `padding`, `controller`, `columnStyle` and 4 more.
- [`StyledBreadcrumb`](parts/breadcrumb.md): Where somebody is, such as in a folder in a folder. Needs `crumbs`. Takes `crumbStyle`, `semanticLabel`.
- [`StyledCrumb`](parts/breadcrumb.md): One of the pages in a `StyledBreadcrumb`. Needs `label`. Takes `onPressed`.
- [`StyledCommandPalette`](parts/command-palette.md): What is in a command palette, for a page, a sheet or a dialog of your own. Needs `commands`. Takes `hintText`, `emptyText`, `autofocus`, `onSelected`, `fieldStyle`, `groupStyle`, `itemStyle`, `semanticLabel`.
- [`showStyledCommandPalette`](parts/command-palette.md): Opens a command palette: a field that finds one of many `commands` while somebody types. Needs `context`, `commands`. Takes `hintText`, `emptyText`, `style`, `fieldStyle`, `groupStyle`, `itemStyle`, `semanticLabel`, `barrierColor` and 1 more.
- [`StyledCommand`](parts/command-palette.md): Something that somebody can do in an app, for a command palette. Needs `label`, `onPressed`. Takes `icon`, `detail`, `shortcut`, `group`, `keywords`.
- [`StyledCommandShortcut`](parts/command-palette.md): Opens a command palette with Ctrl and K, or with Cmd and K on a Mac. Needs `onOpen`, `child`. Takes `shortcuts`.
- [`StyledMentions`](parts/mentions.md): Lets somebody mention something in a text field, such as people after an "@", or choose something to do after a "/". Needs `triggers`, `child`. Takes `colorOf`, `style`, `titleStyle`, `itemStyle`, `mentionStyle`.
- [`StyledMenuBar`](parts/menu-bar.md): All commands of an app in some menus beside each other, as on a computer. Needs `menus`. Takes `style`, `barItemStyle`, `menuStyle`, `itemStyle`, `semanticLabel`.
- [`StyledMenu`](parts/menu-bar.md): One of the menus of a `StyledMenuBar`. Needs `label`, `items`.
- [`StyledNavigationBar`](parts/navigation-bar.md): The main parts of an app, in a bar at the bottom of the screen. Needs `destinations`, `selectedIndex`, `onDestinationSelected`. Takes `style`, `itemStyle`, `indicatorStyle`, `semanticLabel`.
- [`StyledDestination`](parts/navigation-bar.md): One of the main parts of an app, for a `StyledNavigationBar`, a `StyledNavigationRail` or a `StyledAppShell`. Needs `icon`, `label`. Takes `selectedIcon`, `badge`, `semanticLabel`, `enabled`.
- [`StyledNavigationRail`](parts/navigation-bar.md): The main parts of an app, along the side of a wide window. Needs `destinations`, `selectedIndex`, `onDestinationSelected`. Takes `leading`, `trailing`, `style`, `itemStyle`, `indicatorStyle`, `semanticLabel`.
- [`StyledNavigationDrawer`](parts/navigation-drawer.md): The main parts of an app, in a column along the side of a wide window. Needs `selectedIndex`, `onDestinationSelected`. Takes `destinations`, `sections`, `header`, `footer`, `style`, `itemStyle`, `indicatorStyle`, `titleStyle` and 1 more.
- [`StyledNavigationSection`](parts/navigation-drawer.md): Some of the destinations in a `StyledNavigationDrawer` that belong together. Needs `destinations`. Takes `title`.
- [`StyledPageDots`](parts/page-dots.md): A dot for each page, such as below some pictures that somebody swipes through. Needs `page`, `pageCount`. Takes `onPageChanged`, `dotStyle`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledPagination`](parts/pagination.md): The numbers of the pages of a long list, between two arrows. Needs `page`, `pageCount`, `onPageChanged`. Takes `buttonStyle`, `semanticLabel`.
- [`StyledStepProgress`](parts/step-progress.md): The steps of something that takes some time, such as an order, and how far somebody is. Needs `steps`, `currentStep`. Takes `onStepPressed`, `direction`, `markStyle`, `labelStyle`, `lineStyle`, `semanticLabel`.
- [`StyledStep`](parts/step-progress.md): A step of a `StyledStepProgress`. Needs `label`.
- [`StyledTabBar`](parts/tab-bar.md): Tabs for the parts of a page, with a line that moves to the chosen one. Needs `tabs`, `selectedIndex`, `onChanged`. Takes `isScrollable`, `direction`, `style`, `tabStyle`, `indicatorStyle`, `semanticLabel`.
- [`StyledTab`](parts/tab-bar.md): One tab of a `StyledTabBar`. Needs `label`. Takes `icon`, `badge`, `child`, `semanticLabel`, `enabled`.

## Containers

- [`StyledAccordion`](parts/accordion.md): Titles that open what is below them, such as questions with their answers. Needs `children`. Takes `multiple`, `collapsible`, `expanded`, `initiallyExpanded`, `onExpansionChanged`, `trailing`, `headingLevel`, `style` and 3 more.
- [`StyledAvatar`](parts/avatar.md): The picture of a person, or the first letters of the name. Needs `name`. Takes `image`, `child`, `size`, `style`.
- [`StyledAvatarGroup`](parts/avatar.md): Some people beside each other, such as all that work on something. Needs `avatars`. Takes `max`, `semanticLabel`, `style`.
- [`StyledBadge`](parts/badge.md): A number or a dot that says that there is something new. Takes `count`, `max`, `tone`, `semanticLabel`, `style`, `child`.
- [`StyledCard`](parts/card.md): A box around some things that belong together. Needs `child`. Takes `onPressed`, `selected`, `style`, `focusNode`, `autofocus`.
- [`StyledCarousel`](parts/carousel.md): Some pages beside each other, such as pictures, which somebody swipes through. Needs `itemCount`, `itemBuilder`. Takes `controller`, `loop`, `buttonStyle`, `dotStyle`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledDataTable`](parts/data-table.md): Many rows with the same columns that somebody can sort, open and select. Needs `rows`, `columns`. Takes `rowId`, `selected`, `onSelectedChanged`, `onRowPressed`, `detailBuilder`, `sort`, `onSortChanged`, `pageSize` and 7 more.
- [`StyledDataColumn`](parts/data-table.md): A column of a `StyledDataTable` with rows of type `T`. Needs `label`, `textOf`. Takes `cellBuilder`, `sortKey`, `width`, `flex`, `isNumeric`, `alignment`.
- [`StyledDataSort`](parts/data-table.md): What the rows of a `StyledDataTable` are sorted by. First `column`, without a name. Takes `isDescending`.
- [`StyledDescriptionList`](parts/description-list.md): Names with what belongs to them, such as the facts about an order. Needs `items`. Takes `direction`, `termStyle`, `descriptionStyle`.
- [`StyledDescription`](parts/description-list.md): One of the facts in a `StyledDescriptionList`. Needs `term`, `description`.
- [`StyledDisclosure`](parts/disclosure.md): A title that opens what is below it, such as a question with its answer. Needs `title`, `child`. Takes `leading`, `trailing`, `value`, `enabled`, `expanded`, `initiallyExpanded`, `onExpansionChanged`, `headingLevel` and 5 more.
- [`StyledEmptyState`](parts/empty-state.md): What there is to see while a list or a page has nothing in it yet. Needs `title`. Takes `icon`, `message`, `actions`, `style`, `titleStyle`.
- [`StyledListSection`](parts/list-section.md): Some rows in a box, such as the settings for one thing. Needs `children`. Takes `headerText`, `footerText`, `style`, `headerStyle`, `footerStyle`, `separatorStyle`.
- [`StyledListTile`](parts/list-tile.md): One row of a list, such as a message or a setting. Needs `title`. Takes `subtitle`, `leading`, `trailing`, `onPressed`, `selected`, `showArrow`, `enabled`, `style` and 3 more.
- [`StyledMedia`](parts/media.md): A picture that takes its space before it has loaded, so nothing jumps. Needs `image`. Takes `aspectRatio`, `fit`, `caption`, `style`, `captionStyle`, `semanticLabel`.
- [`StyledMessageBubble`](parts/message-bubble.md): One message of a conversation. Needs `text`. Takes `outgoing`, `position`, `sender`, `time`, `status`, `onRetry`, `style`, `noteStyle` and 1 more.
- [`StyledReorderableList`](parts/reorderable-list.md): A list that somebody can put in another order. Needs `items`, `labelOf`, `onReorder`, `itemBuilder`. Takes `itemStyle`.
- [`StyledScrollArea`](parts/scroll-area.md): A part of a page that scrolls by itself, with a scrollbar. Needs `child`. Takes `controller`, `axis`, `thumbVisibility`, `scrollbarStyle`, `thumbStyle`, `semanticLabel`, `focusNode`, `autofocus`.
- [`StyledScrollBehavior`](parts/scroll-behavior.md): How everything scrolls in a `StyledApp`.
- [`StyledSectionHeader`](parts/section-header.md): The title of a part of a page. Needs `title`. Takes `trailing`, `headingLevel`, `style`.
- [`StyledSeparator`](parts/separator.md): A thin line between two things. Takes `direction`, `indent`, `endIndent`, `label`, `style`.
- [`StyledSplitView`](parts/split-view.md): Two parts of a page with a handle between them, so somebody can give one of them more space. Needs `first`, `second`. Takes `axis`, `initialFraction`, `onFractionChanged`, `minFirst`, `minSecond`, `handleStyle`, `semanticLabel`, `focusNode` and 1 more.
- [`StyledSwipeActions`](parts/swipe-actions.md): A row with buttons behind it, which a finger swipes to the side to get there. Needs `child`. Takes `startActions`, `endActions`, `fullSwipe`.
- [`StyledSwipeAction`](parts/swipe-actions.md): One of the buttons behind a row with `StyledSwipeActions`. Needs `label`, `onPressed`. Takes `icon`, `isDestructiveAction`, `style`.
- [`StyledTable`](parts/table.md): Some rows with the same columns, such as the prices of a few things. Needs `columns`, `rows`. Takes `semanticLabel`, `style`, `headerStyle`, `rowStyle`.
- [`StyledTableColumn`](parts/table.md): A column of a `StyledTable`. Needs `label`. Takes `width`, `flex`, `isNumeric`, `alignment`.
- [`StyledTag`](parts/tag.md): A word or two about something, such as "Draft" or "Paid". Needs `label`. Takes `icon`, `tone`, `style`.
- [`StyledTimeline`](parts/timeline.md): What has happened, one after the other. Needs `entries`. Takes `markStyle`, `lineStyle`, `timeStyle`.
- [`StyledTimelineEntry`](parts/timeline.md): One thing that has happened, in a `StyledTimeline`. Needs `title`. Takes `timeText`, `tone`, `icon`, `markStyle`, `child`.
- [`StyledTree`](parts/tree.md): Items in branches that open and close, such as folders with their files. Needs `roots`, `childrenOf`, `labelOf`. Takes `iconOf`, `selected`, `onActivate`, `expanded`, `initiallyExpanded`, `onExpansionChanged`, `indent`, `itemStyle` and 1 more.

## Overlays

- [`showStyledActionSheet`](parts/action-sheet.md): Shows what somebody can do with one thing. On a phone, this is a list at the bottom of the screen, close to the thumb. If the window is at least `dialogFrom` wide, it is in the middle. Needs `context`, `actions`. Takes `title`, `message`, `cancelLabel`, `style`, `titleStyle`, `itemStyle`, `semanticLabel`, `dialogFrom` and 3 more.
- [`StyledContextMenu`](parts/context-menu.md): A menu for whatever is in it, such as a picture or a row of a list. Needs `items`, `child`. Takes `style`, `menuStyle`, `itemStyle`, `semanticLabel`, `regionLabel`, `mergeSemantics`.
- [`showStyledDialog`](parts/dialog.md): Opens a dialog in front of the page. Needs `context`, `builder`. Takes `title`, `style`, `titleStyle`, `semanticLabel`, `isScrollable`, `barrierDismissible`, `barrierColor`, `morphs`.
- [`StyledAlertAction`](parts/dialog.md): One of the buttons of `showStyledAlert`, or of an action sheet. Needs `label`. Takes `value`, `isDestructiveAction`, `style`.
- [`showStyledAlert`](parts/dialog.md): Asks something that somebody has to answer, or says something important. Needs `context`, `title`, `actions`. Takes `message`, `content`, `style`, `titleStyle`, `barrierDismissible`, `barrierColor`, `morphs`.
- [`StyledHoverCard`](parts/hover-card.md): Shows a little more about something while a mouse rests on it, for example about a person whose name is in a text. Needs `builder`, `child`. Takes `placement`, `style`, `semanticLabel`.
- [`StyledMenuButton`](parts/menu-button.md): A button that opens a menu. Needs `items`, `child`. Takes `placement`, `morphs`, `enabled`, `style`, `menuStyle`, `itemStyle`, `semanticLabel`, `focusNode`.
- [`StyledMenuItem`](parts/menu-button.md): One item of a `StyledMenuButton` or of any other menu. Needs `label`, `onPressed`. Takes `icon`, `shortcut`, `trailing`, `selected`, `isDestructiveAction`, `startsGroup`, `style`.
- [`StyledPopupButtonBuilder`](parts/menu-button.md): Builds something that opens and closes a menu or a popover with `toggle`, which is null if there is nothing to open.
- [`StyledPopover`](parts/popover.md): A button that opens a small surface beside it, for anything that is too much for the page. Needs `builder`, `child`. Takes `placement`, `morphs`, `enabled`, `style`, `popoverStyle`, `isScrollable`, `semanticLabel`, `focusNode`.
- [`showStyledBottomSheet`](parts/sheet.md): Opens a sheet that comes from the bottom of the screen. In a wide window, it is in the middle, like a dialog. Needs `context`, `builder`. Takes `title`, `dialogFrom`, `heightFractions`, `style`, `titleStyle`, `handleStyle`, `semanticLabel`, `isScrollable` and 5 more.
- [`showStyledSideSheet`](parts/side-sheet.md): Opens a sheet that comes from the side of the screen, for example with all filters of a list. Needs `context`, `builder`. Takes `title`, `isAtEnd`, `style`, `titleStyle`, `semanticLabel`, `isScrollable`, `enableDrag`, `barrierDismissible` and 2 more.
- [`StyledTooltip`](parts/tooltip.md): Says what something is, for example a button with only an icon. Needs `message`, `child`. Takes `placement`, `style`.
- [`StyledTour`](parts/tour.md): Shows somebody a page, one thing after the other. Needs `steps`, `step`, `onStepChanged`, `child`. Takes `style`, `titleStyle`, `barrierColor`.
- [`StyledTourStep`](parts/tour.md): One step of a `StyledTour`. Needs `title`. Takes `target`, `message`, `placement`, `shape`.

## Feedback

- [`StyledBanner`](parts/banner.md): A message in a page that stays there while it matters. Takes `isShown`, `icon`, `tone`, `title`, `message`, `actions`, `onDismissed`, `style` and 1 more.
- [`StyledMeter`](parts/meter.md): Shows how much of something is in use. Needs `value`. Takes `min`, `max`, `low`, `high`, `optimum`, `labelText`, `valueFormat`, `style` and 4 more.
- [`StyledProgressBar`](parts/progress-bar.md): Shows how much of something is done, or only that something is going on. Needs `value`. Takes `style`, `fillStyle`, `semanticLabel`.
- [`StyledProgressRing`](parts/progress-ring.md): Shows how much of something is done with a ring, or only that something is going on. Takes `value`, `style`, `fillStyle`, `semanticLabel`, `child`.
- [`StyledRefreshIndicator`](parts/refresh-indicator.md): Loads something again when somebody pulls it down at its top. Needs `onRefresh`, `child`. Takes `style`.
- [`StyledRefreshIndicatorState`](parts/refresh-indicator.md): Knows whether a `StyledRefreshIndicator` loads something.
- [`StyledSkeleton`](parts/skeleton.md): What is in the place of something that is still loading. Takes `width`, `height`, `lines`, `style`, `semanticLabel`, `child`.
- [`StyledStatusView`](parts/status-view.md): Says that something loads or has failed, in the place where it will be. Needs `title`. Takes `icon`, `message`, `actions`, `style`, `titleStyle`.
- [`showStyledToast`](parts/toast.md): Shows a short message in front of the whole app, for a while. Needs `context`, `message`. Takes `title`, `tone`, `icon`, `actionLabel`, `onAction`, `duration`, `style`.
- [`StyledToastController`](parts/toast.md): Closes a message of `showStyledToast` before its time is up.
- [`StyledToaster`](parts/toast.md): Keeps the messages of `showStyledToast` in front of its `child`, which is one part of a window. Needs `child`.
- [`KeepToastsAbove`](parts/keep-toasts-above.md): Keeps the messages of `showStyledToast` above its `child`, which is something at the bottom of a page. Takes `child`.

## Charts

- [`StyledChartSeries`](parts/chart-series.md): One line, one area, or the bars of one color in a chart. Needs `label`, `values`. Takes `style`.
- [`StyledAreaChart`](parts/area-chart.md): Lines with an area between them and zero, to show how much of something there is over time. Needs `series`, `semanticLabel`. Takes `labels`, `semanticSummary`, `height`, `valueFormat`, `emptyText`, `hasTable`, `style`, `gridStyle` and 2 more.
- [`StyledBarChart`](parts/bar-chart.md): Numbers as bars, to compare them with each other. Needs `series`, `semanticLabel`. Takes `labels`, `semanticSummary`, `height`, `isStacked`, `onPressed`, `valueFormat`, `emptyText`, `hasTable` and 4 more.
- [`StyledGauge`](parts/gauge.md): Shows a number on a part of a ring, for example how fast something is. Needs `value`. Takes `min`, `max`, `low`, `high`, `optimum`, `labelText`, `valueFormat`, `size` and 5 more.
- [`StyledHeatmap`](parts/heatmap.md): Numbers in rows and columns as colors, to show where most of them are. Needs `values`, `semanticLabel`. Takes `rowLabels`, `columnLabels`, `min`, `max`, `semanticSummary`, `height`, `valueFormat`, `emptyText` and 5 more.
- [`StyledLineChart`](parts/line-chart.md): Numbers as lines, to show how they change over time. Needs `series`, `semanticLabel`. Takes `labels`, `semanticSummary`, `height`, `startsAtZero`, `valueFormat`, `emptyText`, `hasTable`, `style` and 3 more.
- [`StyledPieChart`](parts/pie-chart.md): The parts of something, as slices of a circle. Needs `slices`, `semanticLabel`. Takes `centerText`, `centerLabelText`, `holeFraction`, `semanticSummary`, `height`, `valueFormat`, `emptyText`, `style` and 2 more.
- [`StyledPieSlice`](parts/pie-chart.md): A part of a `StyledPieChart`. Needs `label`, `value`. Takes `style`.
- [`StyledScatterChart`](parts/scatter-chart.md): Many things with two numbers each, to see whether these go together. Needs `series`, `semanticLabel`. Takes `xLabelText`, `yLabelText`, `semanticSummary`, `height`, `valueFormat`, `xValueFormat`, `emptyText`, `hasTable` and 4 more.
- [`StyledChartPoint`](parts/scatter-chart.md): Something with two numbers in a `StyledScatterChart`. First `x`, `y`, without a name. Takes `label`.
- [`StyledScatterSeries`](parts/scatter-chart.md): Some points of the same kind in a `StyledScatterChart`. Needs `label`, `points`. Takes `style`.
- [`StyledSparkline`](parts/sparkline.md): A small line without any texts, to show how a number has changed. It is made for a tile, a table or a list. Needs `values`. Takes `isFilled`, `style`, `semanticLabel`.
- [`StyledStat`](parts/stat.md): An important number, for example how much a shop has sold today. Needs `labelText`, `valueText`. Takes `changeText`, `change`, `isGood`, `detailText`, `icon`, `history`, `onPressed`, `style` and 5 more.

## Chats, and what changes

- [`StyledAnimatedRows`](parts/animated-rows.md): Some rows below each other that show what has changed about them. A new one opens its place and comes, one that is gone closes it again, and all others move over. Needs `items`, `itemBuilder`. Takes `keyOf`, `spacing`, `style`.
- [`StyledArrivingText`](parts/arriving-text.md): A text that is still being written, such as an answer of an AI, or what somebody says. First `data`, without a name. Needs `done`. Takes `isNew`, `style`, `cursorStyle`.
- [`StyledCodeBlock`](parts/code-block.md): Some lines of code, a command, or anything else that somebody may want to copy. First `code`, without a name. Takes `label`, `lineNumbers`, `wrap`, `textDirection`, `copyable`, `onCopy`, `style`, `labelStyle` and 2 more.
- [`StyledCounter`](parts/counter.md): A number whose digits roll to the next one, such as a price, a score, or how many people like something. First `value`, without a name. Takes `format`, `stagger`, `style`.
- [`StyledFollowEnd`](parts/follow-end.md): A list that stays at its end while new rows come in there, such as a chat or a log. Needs `controller`, `child`. Takes `keepInView`, `alignment`, `newCount`, `newLabel`, `onFollowingChanged`, `semanticLabel`, `style`.
- [`StyledSoundBars`](parts/sound-bars.md): The bars of a voice message, which show how loud it is, and how much of it somebody has heard. Needs `levels`, `position`, `duration`. Takes `onSeek`, `semanticLabel`, `style`, `barStyle`.
- [`StyledSwap`](parts/swap.md): Something that turns into something else, such as the icon of a button, a word in a sentence, or a whole card. Needs `value`, `builder`. Takes `alignment`, `style`.
- [`StyledWorkMark`](parts/work-mark.md): Shows how something stands that somebody works on: it waits, goes on, needs an answer, is paused, is done, or has failed. Needs `state`. Takes `semanticLabel`, `style`.
