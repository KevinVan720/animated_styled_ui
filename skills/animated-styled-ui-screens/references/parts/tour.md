# Tour

## `StyledTour`

Shows somebody a page, one thing after the other.

```dart
StyledTour(
  steps: [
    StyledTourStep(
      target: searchKey,
      title: 'Search',
      message: 'Find any note by its words.',
    ),
    const StyledTourStep(
      title: 'All set',
      message: 'You can see this again in the settings.',
    ),
  ],
  step: step,
  onStepChanged: (step) => setState(() => this.step = step),
  child: const NotesPage(),
)
```

The page gets darker around the `StyledTourStep.target`, and a card beside
that says what it is for. For the next step, both move to the next target.
If that is in a list, the list scrolls to it, but it has to be built
already.

Nobody can use the page until this is over. The escape key, the back button
of a phone, and the cross in the card end it before the last step.

It covers the whole window, also if it is only around a part of a page. It
needs the navigator of the app around it.

**`StyledTour(…)`**

- `required List<StyledTourStep> steps`: What there is to show, in this order.
- `required int? step`: Which one of the `steps` somebody sees now. Without one, there is only the page.
- `required ValueChanged<int?> onStepChanged`: Called with another step, or with null at the end.
- `Style? style`: What the card looks like, on top of `StyledThemeData.tour`. Its `Style.motion` says how everything moves to the next target.
- `Style? titleStyle`: What its title looks like, on top of `StyledThemeData.tourTitle`.
- `Color barrierColor = const Color(0x66000000)`: The color in front of the page.
- `required Widget child`: The page.

## `StyledTourStep`

One step of a `StyledTour`.

**`StyledTourStep(…)`**

- `GlobalKey? target`: The key of the widget that this is about. Without one, the card is in the middle of the page, for example with a last word.
- `required String title`: What the `target` is.
- `String? message`: What somebody can do with it.
- `RawPopoverPlacement placement = const RawPopoverPlacement(align: RawPopoverAlign.center, gap: 8, margin: 16)`: Where the card is: below the `target`, unless there is too little space.
- `ShapeBorder? shape`: The shape of the hole around the `target`. Without this, it is the shape of the target itself, or a box with round corners if that has none.

See also [`RawPopoverAlign`](../raw.md#rawpopoveralign), [`RawPopoverPlacement`](../raw.md#rawpopoverplacement).
