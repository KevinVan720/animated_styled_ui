# Button

## `StyledButton`

A button that only needs a style.

```dart
StyledButton(
  onPressed: save,
  style: const Style(color: Color(0xFF16A34A), shape: StadiumBorder()),
  child: const Text('Save'),
)
```

While it is hovered or pressed, it gets a little darker or lighter, whatever
color it has. With `Style.hovered` and `Style.pressed`, you decide that
yourself.

Beside an important button, a less important one is a
`StyledButton.secondary`, and one that deletes something is a
`StyledButton.destructive`. A `StyledButton.plain` has no box around it. For
other kinds, such as one with only a border, use other styles. They can be
constants that the whole app shares.

The most important thing that somebody can do on a page can be a
`StyledButton.floating` in front of it. For a button with only an icon,
there is a `StyledIconButton`.

**`StyledButton(…)`**

- `required VoidCallback? onPressed`: Called for a tap, and for the enter key or the space bar. Without it, and without an `onLongPress`, the button is disabled.
- `VoidCallback? onLongPress`: Called if somebody holds the button for a while.
- `bool busy = false`: Whether it is still doing what somebody has pressed it for, such as sending something. Then a line runs around in the place of the `icon`. Nobody can press it again until it is done. Unlike a disabled button, it keeps its colors, and also the focus. So a second press of the enter key doesn't press something else.
- `Style? style`: What it looks like, on top of `StyledThemeData.button`, `StyledThemeData.secondaryButton`, `StyledThemeData.plainButton`, `StyledThemeData.destructiveButton` or `StyledThemeData.floatingButton`.
- `String? semanticLabel`: What a screen reader says instead of the texts in the button. A button with only an icon needs one.
- `FocusNode? focusNode`: Lets you give the button the focus.
- `bool autofocus = false`: Whether the button has the focus at the start.
- `Widget? icon`: What is before the `child`, such as an `Icon`.
- `required Widget child`: What is in the button, usually a `Text`.

**`StyledButton.secondary(…)`**: Creates a button that is less important than others, such as "Cancel".

It has the shape, the size and the font of the other buttons, but not
their colors.

- `onPressed`, `onLongPress`, `busy`, `style`, `semanticLabel`, `focusNode`, `autofocus`, `icon`, `child`: as in `StyledButton`

**`StyledButton.plain(…)`**: Creates a button without a box around it, such as "Forgot password?", or
one with only an icon.

Under a mouse, you can see that it has the form of the other buttons.

- `onPressed`, `onLongPress`, `busy`, `style`, `semanticLabel`, `focusNode`, `autofocus`, `icon`, `child`: as in `StyledButton`

**`StyledButton.destructive(…)`**: Creates a button for something that nobody can undo, such as "Delete".

It has the form of the other buttons, but the color of an error.

- `onPressed`, `onLongPress`, `busy`, `style`, `semanticLabel`, `focusNode`, `autofocus`, `icon`, `child`: as in `StyledButton`

**`StyledButton.floating(…)`**: Creates a round button in front of a page, such as the one that writes a
new message. A `StyledScaffold` has a place for it.

```dart
StyledButton.floating(
  onPressed: write,
  icon: const Icon(penIcon),
  semanticLabel: 'New message',
)
```

With a `child`, such as a `Text`, it gets wider, and it moves there if the
text appears later.

- `required Widget icon`: What is before the `child`, such as an `Icon`.
- `Widget? child`: What is in the button, usually a `Text`.
- `onPressed`, `onLongPress`, `busy`, `style`, `semanticLabel`, `focusNode`, `autofocus`: as in `StyledButton`

## `StyledToggle`

A button that stays on until somebody taps it again, such as a filter, a
favorite, or a card to choose. Several of them can be in a
`StyledToggleGroup`.

```dart
StyledToggle(
  selected: isBold,
  onChanged: (isBold) => setState(() => this.isBold = isBold),
  style: const Style(selected: Style(color: Color(0xFFF59E0B))),
  child: const Text('Bold'),
)
```

**`StyledToggle(…)`**

- `required bool selected`: Whether it is on.
- `required ValueChanged<bool>? onChanged`: Called with the new value. Without it, the toggle is disabled.
- `Style? style`: What it looks like, on top of `StyledThemeData.toggle`. While it is on, it is in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader says instead of the texts in the toggle. One with only an icon needs it.
- `FocusNode? focusNode`: Lets you give the toggle the focus.
- `bool autofocus = false`: Whether the toggle has the focus at the start.
- `required Widget child`: What is in the toggle, such as a `Text` or an `Icon`.

See also [`StyledIconButton`](icon-button.md), [`StyledToggleGroup`](toggle-group.md).
