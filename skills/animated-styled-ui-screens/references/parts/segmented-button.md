# Segmented button

## `StyledSegmentedButton`

A few options beside each other, of which one is chosen.

```dart
StyledSegmentedButton(
  options: const {'day': Text('Day'), 'week': Text('Week')},
  value: view,
  onChanged: (view) => setState(() => this.view = view),
  indicatorStyle: const Style(shape: StadiumBorder()),
)
```

An indicator moves behind the chosen one. All options have the same size.
If the parent wants the button to be wider, they share the space. If there is
too little for their words, they are below each other.

In a `StyledToggleGroup`, more than one can be chosen.

**`StyledSegmentedButton(…)`**

- `required Map<T, Widget> options`: The options, and what is in each segment, such as a `Text` or an `Icon`.
- `required T? value`: The chosen option. With null, none of them is.
- `required ValueChanged<T>? onChanged`: Called when somebody chooses another option. Without it, the button is disabled.
- `bool Function(T option)? isOptionEnabled`: Whether somebody can choose an option. Without it, that is always so.
- `Axis direction = Axis.horizontal`: Whether the segments are beside or below each other.
- `Style? style`: What the box around the segments looks like, on top of `StyledThemeData.segmentedButton`.
- `Style? segmentStyle`: What each segment looks like, on top of `StyledThemeData.segment`. The chosen one is in the state `WidgetState.selected`.
- `Style? indicatorStyle`: What is behind the chosen segment, on top of `StyledThemeData.segmentIndicator`. Its `Style.motion` says how it moves from one to the next.
- `String? semanticLabel`: What a screen reader calls the whole button.

See also [`StyledToggleGroup`](toggle-group.md).
