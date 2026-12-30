# Card

## `StyledCard`

A box around some things that belong together.

```dart
StyledCard(
  onPressed: open,
  style: const Style(color: Color(0xFFEEF2FF)),
  child: const Text('Our trip to the sea'),
)
```

With `onPressed`, all of it is one button. There can still be others in it,
such as one that opens a menu. A tap on those has nothing to do with the
card, and a screen reader finds each of them on its own.

It is as large as its `child`. To fill the whole width, give it a
`Style.width` of `double.infinity`. With a `Style.padding` of zero, a
picture in it reaches the edges, and is cut off at the corners.

**`StyledCard(…)`**

- `VoidCallback? onPressed`: Called for a tap, and for the enter key or the space bar. Without it, the card is only a box.
- `bool? selected`: Whether it is chosen, for example one of several plans. With null, nobody can choose it.
- `Style? style`: What it looks like, on top of `StyledThemeData.card`. While it is chosen, it is in the state `WidgetState.selected`.
- `FocusNode? focusNode`: Lets you give the card the focus, if it has an `onPressed`.
- `bool autofocus = false`: Whether the card has the focus at the start.
- `required Widget child`: What is in the box. A screen reader reads its texts as the name of the button.
