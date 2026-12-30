# Pagination

## `StyledPagination`

The numbers of the pages of a long list, between two arrows.

```dart
StyledPagination(
  page: page,
  pageCount: (results.length / 20).ceil(),
  onPageChanged: (page) => setState(() => this.page = page),
)
```

If there are many pages, there are only the first one, the last one, and
those around the current one. The less space there is, the fewer they are.
In the end, there is only something like "3 of 12".

**`StyledPagination(…)`**

- `required int page`: The current page. The first one is 0.
- `required int pageCount`: How many pages there are.
- `required ValueChanged<int>? onPageChanged`: Called with the page that somebody wants to see. Without this, nobody can use the buttons.
- `Style? buttonStyle`: What each button looks like, on top of `StyledThemeData.pageButton`. That of the current page is in the state `WidgetState.selected`. Its box moves there from the page before. How it does that is the `Style.motion` of this state.
- `String? semanticLabel`: What a screen reader calls all of them, for example "Results".
