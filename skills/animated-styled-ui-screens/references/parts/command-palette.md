# Command palette

## `StyledCommandPalette`

What is in a command palette, for a page, a sheet or a dialog of your own.

```dart
showStyledBottomSheet(
  context: context,
  isScrollable: false,
  builder: (context) => StyledCommandPalette(
    commands: commands,
    onSelected: (command) {
      Navigator.pop(context);
      command.onPressed!();
    },
  ),
)
```

It has no box around it. If there is too little space, the commands scroll
below the field. To open it in front of the page, use
`showStyledCommandPalette`.

**`StyledCommandPalette(…)`**

- `required List<StyledCommand> commands`: What there is to find. While the field is empty, these are all there, in their order.
- `String? hintText`: What is in the field while it is empty. Without this, it is "Search" in the language of the app.
- `String? emptyText`: What is below the field if it finds nothing. Without this, it is "No results" in the language of the app.
- `bool autofocus = false`: Whether the field has the focus at the start.
- `ValueChanged<StyledCommand>? onSelected`: Called for a command that somebody has chosen, in place of its `StyledCommand.onPressed`.
- `Style? fieldStyle`: What the field looks like, on top of `StyledThemeData.commandField`.
- `Style? groupStyle`: What the title of each group looks like, on top of `StyledThemeData.commandGroup`.
- `Style? itemStyle`: What each command looks like, on top of `StyledThemeData.menuItem`. The one that the enter key does is in the state `WidgetState.focused`.
- `String? semanticLabel`: What a screen reader calls the commands. Without this, it is "Commands" in the language of the app.

## `showStyledCommandPalette`

Opens a command palette: a field that finds one of many `commands` while
somebody types.

```dart
showStyledCommandPalette(
  context: context,
  hintText: 'What do you want to do?',
  commands: [
    StyledCommand(
      label: 'New note',
      icon: const Icon(Icons.add),
      shortcut: const SingleActivator(LogicalKeyboardKey.keyN, meta: true),
      onPressed: create,
    ),
    StyledCommand(label: 'Settings', onPressed: openSettings),
  ],
);
```

The arrow keys go through what it finds, the enter key does it, and the
escape key closes the palette. The first one is what fits best.

The `style` goes on top of `StyledThemeData.commandPalette`. For all other
parameters, see `StyledCommandPalette`. To open it with a shortcut, use a
`StyledCommandShortcut`.

If it `morphs`, it grows out of what somebody has just pressed, see
`showStyledDialog`.

**`showStyledCommandPalette(…) → Future<void>`**

- `required BuildContext context`
- `required List<StyledCommand> commands`
- `String? hintText`
- `String? emptyText`
- `Style? style`
- `Style? fieldStyle`
- `Style? groupStyle`
- `Style? itemStyle`
- `String? semanticLabel`
- `Color barrierColor = const Color(0x66000000)`
- `bool? morphs`

## `StyledCommand`

Something that somebody can do in an app, for a command palette.

**`StyledCommand(…)`**

- `required String label`: Its text.
- `required VoidCallback? onPressed`: Called after the palette has closed. Without it, the command is disabled.
- `Widget? icon`: What is before the text.
- `String? detail`: What helps to tell it from others, such as the project of a task. It is at the end, in a paler color.
- `MenuSerializableShortcut? shortcut`: The keys that do the same. This only shows them: the app has to listen to them, for example with a `CallbackShortcuts`.
- `String? group`: The title above it, and above all others with the same one.
- `List<String> keywords = const []`: Other words that find it. The `label`, the `detail` and the `group` do that already.

## `StyledCommandShortcut`

Opens a command palette with Ctrl and K, or with Cmd and K on a Mac.

```dart
StyledCommandShortcut(
  onOpen: () => showStyledCommandPalette(
    context: context,
    commands: commands,
  ),
  child: const HomePage(),
)
```

This can be around a whole app or around one of its pages, and it doesn't
matter where the focus is. Around a page, it does nothing while something
is in front of that, such as a dialog.

A phone has no such keys, so there should also be a button that does the
same.

**`StyledCommandShortcut(…)`**

- `List<ShortcutActivator> shortcuts = const [SingleActivator(LogicalKeyboardKey.keyK, control: true), SingleActivator(LogicalKeyboardKey.keyK, meta: true)]`: The shortcuts. Each of them opens the palette.
- `required FutureOr<void> Function() onOpen`: Opens the palette. If this returns a future, the shortcut does nothing until that completes. So nothing opens twice.
- `required Widget child`: The app, or a page of it.

See also [`showStyledBottomSheet`](sheet.md), [`showStyledDialog`](dialog.md).
