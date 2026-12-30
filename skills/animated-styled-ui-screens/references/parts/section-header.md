# Section header

## `StyledSectionHeader`

The title of a part of a page.

```dart
StyledSectionHeader(
  title: 'Photos',
  trailing: StyledButton.plain(
    onPressed: showAll,
    child: const Text('Show all'),
  ),
)
```

A screen reader can jump from one to the next.

**`StyledSectionHeader(…)`**

- `required String title`: The title.
- `Widget? trailing`: What is at its end, such as a button. If there is too little space, it is below the title.
- `int? headingLevel`: Which level the title has in the outline of a page, from 1 to 6. A screen reader in a browser says it.
- `Style? style`: What it looks like, on top of `StyledThemeData.sectionHeader`.

See also [`StyledButton`](button.md).
