# Dashed border

## `DashedBorder`

Cuts the border of a `Style` into dashes.

```dart
const Style(
  side: BorderSide(color: Color(0xFF1D4ED8), width: 2),
  painter: DashedBorder(),
)
```

The `Style.side` still says what the border looks like, and it goes along
with any `Style.shape`. With another painter, such as
`const StylePainter()`, it is a line again.

**`DashedBorder(…)`**

- `double dash = 5`: How long a dash is. All of them are a little longer or shorter than that, so that they fit around the box.
- `double gap = 4`: How much space there is between two dashes.
