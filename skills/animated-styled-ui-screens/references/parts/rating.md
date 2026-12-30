# Rating

## `StyledRating`

A mark on a short scale, such as one to five stars.

```dart
StyledRating(
  value: stars,
  onChanged: (stars) => setState(() => this.stars = stars),
)
```

A finger or a mouse can also move over the marks, and the arrow keys go to
the next one. If it is `readOnly`, it shows a score, also one in between.

With a `Style.shape`, the marks can be anything else than stars:

```dart
const Style(
  shape: CircleBorder(),
  selected: Style(color: Color(0xFF15803D)),
)
```

For a label, a help or an error, put it in a `StyledField`.

**`StyledRating(…)`**

- `required double value`: How many marks are filled, from 0 to `max`. For the average of no ratings, `0 / 0`, there is none.
- `ValueChanged<double>? onChanged`: Called with the new value. Without it, the rating is disabled, or it is `readOnly`.
- `int max = 5`: How many marks there are.
- `bool allowHalf = false`: Whether somebody can also choose half a mark.
- `bool readOnly = false`: Whether it only shows a score. Then it isn't pale like something that is disabled.
- `Style? style`: What the box around the marks looks like, on top of `StyledThemeData.rating`.
- `Style? markStyle`: What each mark looks like, on top of `StyledThemeData.ratingMark`. What is filled is in the state `WidgetState.selected`. In between, a mark has both looks beside each other.
- `String? semanticLabel`: What a screen reader calls the rating. Without this, it says that it is one.
- `FocusNode? focusNode`: Lets you give the rating the focus.
- `bool autofocus = false`: Whether the rating has the focus at the start.

See also [`StyledField`](field.md).
