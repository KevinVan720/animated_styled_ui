# Scaffold

## `StyledScaffold`

A page of an app.

```dart
StyledScaffold(
  appBar: const StyledAppBar(title: 'Notes'),
  body: ListView(children: notes),
  floatingButton: StyledButton.floating(
    onPressed: addNote,
    icon: const Icon(addIcon),
    semanticLabel: 'New note',
  ),
)
```

Nothing on it is behind the notch or the keyboard, and the messages of
`showStyledToast` stay above its `footer` and its `floatingButton`. If
somebody taps on the status bar of an iPhone, the page scrolls to its top.
For that, its scroll view may not have a controller of its own.

In a sheet or a dialog, it has the color of that, and it is only as high as
it has to be.

**`StyledScaffold(…)`**

- `Widget? appBar`: What is at the top, which is usually a `StyledAppBar`. If that is large, it gets small while the `body` scrolls.
- `required Widget body`: What the page is about. At the bottom of the screen, a list goes on behind the system's own bar. Anything else that is there belongs into the `footer` or into a `SafeArea`.
- `Widget? footer`: What stays at the bottom, also above the keyboard, such as a button to save something. A `StyledNavigationBar` goes down to the edge of the screen, and the keyboard covers it.
- `Widget? floatingButton`: A button in front of the `body`. A list ends above it. With a `ListView.padding` of its own, a list doesn't know about the button and the edges of the screen any more. Then add `MediaQuery.paddingOf` to that, which has space for both.
- `Style? style`: What the page looks like, on top of `StyledThemeData.page`.

See also [`StyledAppBar`](app-bar.md), [`StyledButton`](button.md), [`showStyledToast`](toast.md), [`StyledNavigationBar`](navigation-bar.md).
