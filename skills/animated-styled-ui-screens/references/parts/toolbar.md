# Toolbar

## `StyledToolbar`

A box for icon buttons and other controls that are about the same thing.

```dart
StyledToolbar(
  semanticLabel: 'Format',
  children: [
    StyledIconButton(
      onPressed: undo,
      semanticLabel: 'Undo',
      icon: const Icon(undoIcon),
    ),
    StyledToggleGroup(
      options: const {
        TextStyles.bold: Icon(boldIcon, semanticLabel: 'Bold'),
        TextStyles.italic: Icon(italicIcon, semanticLabel: 'Italic'),
      },
      values: textStyles,
      onChanged: (values) => setState(() => textStyles = values),
    ),
  ],
)
```

The tab key stops at the toolbar once, at the control that was used last.
The arrow keys go from one to the next.

If there is too little space, somebody can scroll to the last ones, or they
go into a menu. See `overflowBuilder`.

**`StyledToolbar(…)`**

- `required List<Widget> children`: The controls, such as a `StyledIconButton`, a `StyledToggleGroup` or a `StyledMenuButton`. A `StyledSeparator` can be between some of them. One that comes and goes needs a `Widget.key`. Then the others make space for it.
- `Axis direction = Axis.horizontal`: Whether they are beside or below each other.
- `Widget Function(BuildContext context, List<int> hidden)? overflowBuilder`: Builds a button for everything that there is no space for. It gets the indexes of these `children`:

  ```dart
  overflowBuilder: (context, hidden) => StyledMenuButton.icon(
    semanticLabel: 'More',
    items: [
      for (final index in hidden)
        StyledMenuItem(label: names[index], onPressed: actions[index]),
    ],
  )
  ```

  The index of a `StyledSeparator` is not in the list. While there is enough space for all, the list is empty, and nobody sees the button. Without this, somebody can scroll to the others.
- `Style? style`: What the box around them looks like, on top of `StyledThemeData.toolbar`.
- `String? semanticLabel`: What a screen reader calls the whole toolbar.

See also [`StyledIconButton`](icon-button.md), [`StyledToggleGroup`](toggle-group.md), [`StyledMenuButton`](menu-button.md), [`StyledSeparator`](separator.md), [`StyledMenuItem`](menu-button.md).
