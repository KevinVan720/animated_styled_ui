# Step progress

## `StyledStepProgress`

The steps of something that takes some time, such as an order, and how far
somebody is.

```dart
StyledStepProgress(
  steps: const [
    StyledStep(label: 'Cart'),
    StyledStep(label: 'Address'),
    StyledStep(label: 'Payment'),
  ],
  currentStep: step,
  onStepPressed: (step) => setState(() => this.step = step),
)
```

In a row, it is as wide as it can be. If there is too little space for all
labels, only that of the current step is there.

**`StyledStepProgress(…)`**

- `required List<StyledStep> steps`: All steps, from the first to the last one.
- `required int currentStep`: The step that somebody is at. The first one is 0. If all of them are done, this is the number of `steps`.
- `ValueChanged<int>? onStepPressed`: Called with a step that is done if somebody wants to go back to it. Without this, nobody can tap the steps.
- `Axis direction = Axis.horizontal`: Whether the steps are beside or below each other.
- `Style? markStyle`: What the mark of each step looks like, on top of `StyledThemeData.stepMark`. If the step is done, it is in the state `WidgetState.selected`. The mark of the current step is in the state `WidgetState.focused`.
- `Style? labelStyle`: What the label of each step looks like, on top of `StyledThemeData.stepLabel`. It is in the same states as the mark.
- `Style? lineStyle`: What a line between two marks looks like, on top of `StyledThemeData.stepLine`. When the step before it is done, it gets filled with its look in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader calls all of it, for example "Your order".

## `StyledStep`

A step of a `StyledStepProgress`.

**`StyledStep(…)`**

- `required String label`: Its name, which is also what a screen reader says.
