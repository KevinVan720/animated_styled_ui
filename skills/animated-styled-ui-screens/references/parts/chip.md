# Chip

## `StyledChip`

A small label that somebody can turn on, or remove.

```dart
StyledChip(
  label: 'Open now',
  selected: isOpenNow,
  onSelected: (selected) => setState(() => isOpenNow = selected),
)
```

Put several of them into a `StyledChipGroup`. For something that nobody can
tap, there is a `StyledTag`.

**`StyledChip(…)`**

- `required String label`: Its text.
- `Widget? icon`: What is before the text.
- `bool selected = false`: Whether it is on.
- `ValueChanged<bool>? onSelected`: Is called with the new value when somebody taps on it.
- `VoidCallback? onDeleted`: Removes it. This adds a button with a cross at the end. The delete and the backspace key do the same while the chip has the focus.
- `Style? style`: What it looks like, on top of `StyledThemeData.chip`. While it is on, it is in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader says in place of the `label`.
- `FocusNode? focusNode`: Controls the focus. If there is only `onDeleted`, this is that of the button with the cross.
- `bool autofocus = false`: Whether it has the focus from the start.

## `StyledChipGroup`

Some chips beside each other, in as many lines as they need.

```dart
StyledChipGroup(
  children: [
    for (final name in names)
      StyledChip(label: name, onDeleted: () => remove(name)),
  ],
)
```

A new chip appears, one that is gone fades away, and all others glide to
their new places. If one that is gone had the focus, the next one gets it.
With another label or in another place, a chip is only still the same one if
it has a key.

**`StyledChipGroup(…)`**

- `double spacing = 8`: How much space is between two chips, and between two lines.
- `required List<Widget> children`: The chips. There can be something else between them, such as a `StyledTag` or a small button.

See also [`StyledTag`](tag.md).
