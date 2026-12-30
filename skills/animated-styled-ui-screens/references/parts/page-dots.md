# Page dots

## `StyledPageDots`

A dot for each page, such as below some pictures that somebody swipes
through.

```dart
StyledPageDots(
  page: page,
  pageCount: pictures.length,
  onPageChanged: (page) => controller.animateToPage(
    page,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
  ),
)
```

A click goes to the page of that dot. For a finger, the dots are too close
to each other, so a tap goes to the next page on that side. The arrow keys
do the same.

If there are many pages, there are only some dots around the current one.
The others come in from the sides.

**`StyledPageDots(…)`**

- `required int page`: The current page. The first one is 0.
- `required int pageCount`: How many pages there are.
- `ValueChanged<int>? onPageChanged`: Called with the page that somebody wants to see. Without this, the dots only show where somebody is.
- `Style? dotStyle`: What each dot looks like, on top of `StyledThemeData.pageDot`. That of the current page is in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader calls the dots, for example "Pictures". It also says which page it is.
- `FocusNode? focusNode`: Knows whether the dots have the focus.
- `bool autofocus = false`: Whether they have the focus from the start.
