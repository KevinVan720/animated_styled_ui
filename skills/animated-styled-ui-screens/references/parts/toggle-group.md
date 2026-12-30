# Toggle group

## `StyledToggleGroup`

A few toggles beside each other, of which any number can be on.

```dart
StyledToggleGroup(
  options: const {
    TextStyles.bold: Icon(boldIcon, semanticLabel: 'Bold'),
    TextStyles.italic: Icon(italicIcon, semanticLabel: 'Italic'),
  },
  values: textStyles,
  onChanged: (values) => setState(() => textStyles = values),
  semanticLabel: 'Text style',
)
```

Each of them looks like a `StyledToggle`. Those that don't fit into the first
line are in the next one. The tab key stops at the group, and the arrow keys
go from one to the next.

If always one of them has to be on, use a `StyledSegmentedButton`.

**`StyledToggleGroup(…)`**

- `required Map<T, Widget> options`: The options, and what is in each toggle, such as a `Text` or an `Icon`.
- `required Set<T> values`: What is on.
- `required ValueChanged<Set<T>>? onChanged`: Called with everything that is on. Without it, all toggles are disabled.
- `bool multiple = true`: Whether several of them can be on. Otherwise, turning one on turns the other one off.
- `bool Function(T option)? isOptionEnabled`: Whether somebody can use an option. Without it, that is always so.
- `Axis direction = Axis.horizontal`: Whether the toggles are beside or below each other.
- `Style? style`: What the box around the toggles looks like, on top of `StyledThemeData.toggleGroup`.
- `Style? toggleStyle`: What each toggle looks like, on top of `StyledThemeData.toggle`. Its `Style.margin` is the space between them.
- `String? semanticLabel`: What a screen reader calls the whole group.

See also [`StyledToggle`](button.md), [`StyledSegmentedButton`](segmented-button.md).
