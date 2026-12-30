# Color picker

## `StyledColorPicker`

Chooses a color, with an area for how strong and how light it is, and a
track for its hue.

```dart
StyledColorPicker(
  value: color,
  onChanged: (color) => setState(() => this.color = color),
  swatches: const [Color(0xFFE11D48), Color(0xFF2563EB)],
)
```

The colors go from the left to the right in every language.

**`StyledColorPicker(…)`**

- `required Color value`: The chosen color.
- `required ValueChanged<Color>? onChanged`: Called with the new color while somebody moves a thumb. Without it, the picker is disabled.
- `ValueChanged<Color>? onChangeStart`: Called when somebody starts to choose a color, and when they are done.
- `ValueChanged<Color>? onChangeEnd`: Called when somebody starts to choose a color, and when they are done.
- `bool showAlpha = false`: Whether there is another track for how opaque the color is.
- `List<Color> swatches = const []`: Some colors to choose with a tap.
- `Style? style`: What the area looks like, on top of `StyledThemeData.colorArea`. The whole picker is as wide as this, and has its `Style.margin`. If the `value` changes, all thumbs and colors move as its `Style.motion` says.
- `Style? trackStyle`: What the tracks for the hue and the opacity look like, on top of `StyledThemeData.colorTrack`.
- `Style? thumbStyle`: What the thumbs look like, on top of `StyledThemeData.colorThumb`. Without a color of their own, they have the one that they are on.
- `Style? swatchStyle`: What each of the `swatches` looks like around its color, on top of `StyledThemeData.colorSwatch`. The check mark in the chosen one has the color of its `Style.textStyle`.
- `String? semanticLabel`: What a screen reader calls all of it, such as "Color of the label".
- `FocusNode? focusNode`: Lets you give the area the focus.
- `bool autofocus = false`: Whether the area has the focus at the start.
