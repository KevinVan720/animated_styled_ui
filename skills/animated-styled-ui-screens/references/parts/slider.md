# Slider

## `StyledSlider`

Chooses a number by moving a thumb along a track.

```dart
StyledSlider(
  value: volume,
  onChanged: (volume) => setState(() => this.volume = volume),
  semanticLabel: 'Volume',
  style: const Style(height: 8),
)
```

It is as wide as it can be. With `Style.width`, you can limit that.

After a tap or a key, the thumb moves to its new place as the `Style.motion`
of the track says. While somebody drags it, it stays below the finger.

**`StyledSlider(…)`**

- `required double value`: The number, from `min` to `max`.
- `required ValueChanged<double>? onChanged`: Called with the new number while somebody moves the thumb. Without it, the slider is disabled.
- `ValueChanged<double>? onChangeStart`: Called when somebody starts to move the thumb, and when they are done.
- `ValueChanged<double>? onChangeEnd`: Called when somebody starts to move the thumb, and when they are done.
- `double min = 0`: The number at the start.
- `double max = 1`: The number at the end.
- `int? divisions`: How many equal steps there are, or null for any number.
- `Style? style`: What the track looks like, on top of `StyledThemeData.slider`. A `Style.padding` keeps the thumb away from the edges. It should be the same at both ends. Otherwise, the thumb is a bit beside the finger.
- `Style? fillStyle`: What the track looks like up to the thumb, on top of `StyledThemeData.sliderFill`. Without a `Style.height`, it is as high as the track.
- `Style? thumbStyle`: What the thumb looks like, on top of `StyledThemeData.sliderThumb`.
- `String? semanticLabel`: What a screen reader calls it.
- `String Function(double value)? semanticFormatterCallback`: What a screen reader says for a number, such as "7 pixels". Otherwise, it says how many percent of the way it is.
- `FocusNode? focusNode`: Lets you give the slider the focus.
- `bool autofocus = false`: Whether the slider has the focus at the start.

## `StyledRangeSlider`

Chooses where something starts and where it ends, with two thumbs on a
track.

```dart
StyledRangeSlider(
  values: price,
  onChanged: (price) => setState(() => this.price = price),
  max: 500,
  startSemanticLabel: 'Lowest price',
  endSemanticLabel: 'Highest price',
)
```

It looks like a `StyledSlider`, and it has the same styles in a theme.

**`StyledRangeSlider(…)`**

- `required RawRangeValues values`: Both numbers, from `min` to `max`.
- `required ValueChanged<RawRangeValues>? onChanged`: Called with the new numbers while somebody moves a thumb. Without it, the slider is disabled.
- `ValueChanged<RawRangeValues>? onChangeStart`: Called when somebody starts to move a thumb, and when they are done.
- `ValueChanged<RawRangeValues>? onChangeEnd`: Called when somebody starts to move a thumb, and when they are done.
- `double min = 0`: The number at the start.
- `double max = 1`: The number at the end.
- `int? divisions`: How many equal steps there are, or null for any number.
- `double minGap = 0`: How far apart the two numbers have to be.
- `Style? style`: What the track looks like, on top of `StyledThemeData.slider`. A `Style.padding` keeps the thumbs away from the edges. It should be the same at both ends. Otherwise, a thumb is a bit beside the finger.
- `Style? fillStyle`: What the track looks like between the thumbs, on top of `StyledThemeData.sliderFill`. Without a `Style.height`, it is as high as the track.
- `Style? thumbStyle`: What both thumbs look like, on top of `StyledThemeData.sliderThumb`.
- `String? startSemanticLabel`: What a screen reader calls each thumb.
- `String? endSemanticLabel`: What a screen reader calls each thumb.
- `String Function(double value)? semanticFormatterCallback`: What a screen reader says for a number, such as "7 euros". Otherwise, it says how many percent of the way it is.

See also [`RawRangeValues`](../raw.md#rawrangevalues).
