# Counter

## `StyledCounter`

A number whose digits roll to the next one, such as a price, a score, or how
many people like something.

```dart
StyledCounter(likes)
```

It has the font of the texts around it, and stands on the same line. That is
also true in the middle of a text, in a `WidgetSpan`. With a `format`, it can
have a unit:

```dart
StyledCounter(
  balance,
  format: (value) => '${value.toStringAsFixed(2)} €',
  style: const Style(textStyle: TextStyle(fontSize: 40)),
)
```

Only the digits roll that change. All of them are equally wide, so nothing
beside them moves. The `Style.hidden` of the `style` says where a digit comes
from if the number goes up. The old one goes on to the other side, and if the
number goes down, it is the other way round:

```dart
// Like the numbers on a real counter.
style: const Style(
  clipBehavior: Clip.hardEdge,
  hidden: Style(opacity: 1, offsetFraction: Offset(0, 1)),
)
```

The number can also change in each frame, for a stopwatch or beside a slider.
Digits that nobody could follow don't roll then, they are just there.

If there is less space than the number needs, it gets smaller. A screen
reader reads all of it at once, and never a digit that is still on its way.

**`StyledCounter(…)`**

- `num value`: The number.
- `String Function(num value)? format`: Writes the number, for example with a unit. Without this, it is written like everybody does in the language of the app.
- `Duration stagger = const Duration(milliseconds: 30)`: How long each digit that changes waits for the one before it.
- `Style? style`: What the box around the number looks like, on top of `StyledThemeData.counter`. Its `Style.motion` is how the digits roll, and its `Style.hidden` is what one looks like before it comes. If the box has a color, no digit can be seen outside of it.
