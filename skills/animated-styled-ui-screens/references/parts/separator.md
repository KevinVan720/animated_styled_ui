# Separator

## `StyledSeparator`

A thin line between two things.

```dart
const StyledSeparator(label: Text('or'))
```

In a `Row`, a vertical one is between things that are beside each other:

```dart
const StyledSeparator(direction: Axis.vertical)
```

It has no space around it. That can be the `spacing` of the `Column` or the
`Row` that it is in, or a `Style.margin`. A screen reader only reads the
`label`.

**`StyledSeparator(…)`**

- `Axis direction = Axis.horizontal`: Where the line goes.
- `double indent = 0`: How much space there is before the line starts.
- `double endIndent = 0`: How much space there is after its end.
- `Widget? label`: What is in the middle of the line, such as a `Text` or an `Icon`.
- `Style? style`: What it looks like, on top of `StyledThemeData.separator`. The `Style.color` is that of the line. The `Style.textStyle` and the `Style.padding` are those of the `label`.
