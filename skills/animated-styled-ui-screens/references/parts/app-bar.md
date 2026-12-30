# App bar

## `StyledAppBar`

The bar at the top of a page, with its name and with what somebody can do
there.

```dart
StyledScaffold(
  appBar: StyledAppBar(
    title: 'Notes',
    actions: [
      StyledIconButton(
        onPressed: addNote,
        semanticLabel: 'New note',
        icon: const Icon(addIcon),
      ),
    ],
  ),
  body: const NoteList(),
)
```

On a page that somebody came to from another one, it has a back button. In
a sheet, and in a dialog that takes the whole screen, that is a button to
close it.

As soon as something has scrolled below it, there is a line between both.
This also works in the `Scaffold` of Material.

**`StyledAppBar(…)`**

- `String? title`: The name of the page.
- `String? subtitle`: Something short about the page, below its `title`.
- `Widget? leading`: What is before the `title`, in place of the back button.
- `List<Widget> actions = const []`: What somebody can do on this page, such as some `StyledIconButton`s. If one of them can go away, it needs a key.
- `bool isLarge = false`: Whether the `title` is large, and below the other things in the bar. In a `StyledScaffold`, it gets small while the page scrolls.
- `Style? style`: What the bar looks like, on top of `StyledThemeData.appBar`. While something has scrolled below it, it is in the state `WidgetState.scrolledUnder`.
- `Style? titleStyle`: What the `title` looks like, on top of `StyledThemeData.appBarTitle`. Its `Style.selfAlignment` can put it in the middle of the bar.

See also [`StyledScaffold`](scaffold.md), [`StyledIconButton`](icon-button.md).
