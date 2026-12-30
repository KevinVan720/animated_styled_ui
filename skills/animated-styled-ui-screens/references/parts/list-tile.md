# List tile

## `StyledListTile`

One row of a list, such as a message or a setting.

```dart
StyledListTile(
  leading: const Icon(languageIcon),
  title: const Text('Language'),
  trailing: const Text('English'),
  showArrow: true,
  onPressed: chooseLanguage,
)
```

If there is a `StyledSwitch`, a `StyledCheckbox` or a `StyledRadio` in it
and no `onPressed`, then the whole row is that control. A tap on the title
changes it, and a screen reader reads the texts as its name:

```dart
StyledListTile(
  title: const Text('Dark mode'),
  trailing: StyledSwitch(
    value: isDark,
    onChanged: (isDark) => setState(() => this.isDark = isDark),
  ),
)
```

With an `onPressed`, both do something else, so the control needs a
`semanticLabel`.

What is added to it opens, and what is gone closes, such as a checkbox while
somebody chooses some of the rows. Several rows belong in a
`StyledListSection`.

**`StyledListTile(…)`**

- `required Widget title`: What it is about, usually a `Text`.
- `Widget? subtitle`: What else there is to say. It is below the `title`.
- `Widget? leading`: What is at the start, such as an `Icon` or a picture.
- `Widget? trailing`: What is at the end, such as a control. A `Text` looks like the `subtitle`. If there is too little space, it is below the `title`.
- `VoidCallback? onPressed`: Called for a tap, and for the enter key or the space bar. Without it, the row is only there to be read, or it belongs to the control in it.
- `bool? selected`: Whether it is the chosen one, such as the message that is open. With null, nobody can choose it.
- `bool showArrow = false`: Whether there is an arrow at the end, because it opens another page.
- `bool enabled = true`: Whether it can be used. A control in it has to know that by itself.
- `Style? style`: What it looks like, on top of `StyledThemeData.listTile`. While it is chosen, it is in the state `WidgetState.selected`.
- `Style? subtitleStyle`: What the `subtitle` looks like, on top of `StyledThemeData.listTileSubtitle`. It has the same states.
- `FocusNode? focusNode`: Lets you give the row the focus, if it has an `onPressed`.
- `bool autofocus = false`: Whether the row has the focus at the start.

See also [`StyledSwitch`](switch.md), [`StyledCheckbox`](checkbox.md), [`StyledRadio`](radio.md), [`StyledListSection`](list-section.md).
