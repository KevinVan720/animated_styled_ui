# Empty state

## `StyledEmptyState`

What there is to see while a list or a page has nothing in it yet.

```dart
StyledEmptyState(
  icon: const Icon(bookIcon),
  title: 'No books yet',
  message: 'Books that you save appear here.',
  actions: [
    StyledButton(onPressed: addBook, child: const Text('Add a book')),
  ],
)
```

It is in the middle of the space that it gets. With a
`Style.selfAlignment`, it is somewhere else. If there is too little space,
such as above a keyboard, it scrolls.

While something loads, or if that fails, use a `StyledStatusView`.

**`StyledEmptyState(…)`**

- `Widget? icon`: What is above the title, such as an `Icon`.
- `required String title`: What is missing.
- `String? message`: Why that is, or what somebody can do about it.
- `List<Widget> actions = const []`: The buttons below the texts. The most important one is the first.
- `Style? style`: What the box around all of that looks like, on top of `StyledThemeData.emptyState`.
- `Style? titleStyle`: What the title looks like, on top of `StyledThemeData.emptyStateTitle`.

See also [`StyledButton`](button.md), [`StyledStatusView`](status-view.md).
