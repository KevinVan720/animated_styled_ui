# Swipe actions

## `StyledSwipeActions`

A row with buttons behind it, which a finger swipes to the side to get there.

```dart
StyledSwipeActions(
  endActions: [
    StyledSwipeAction(
      label: 'Delete',
      icon: const Icon(deleteIcon),
      isDestructiveAction: true,
      onPressed: delete,
    ),
  ],
  child: const Text('Call Ada'),
)
```

After half of the way, the row stays open until somebody taps on one of the
buttons, or anywhere else. An arrow key opens it as well while something in
the row has the focus, and the escape key closes it. A screen reader finds
the actions at the row itself.

Many people don't try to swipe. So there should also be another way to do the
same, such as a menu.

**`StyledSwipeActions(…)`**

- `List<StyledSwipeAction> startActions = const []`: What somebody finds by swiping towards the end. The first one is at the edge.
- `List<StyledSwipeAction> endActions = const []`: What somebody finds by swiping towards the start. The first one is at the edge.
- `bool fullSwipe = true`: Whether a long swipe does what the first of the actions does.
- `required Widget child`: The row.

## `StyledSwipeAction`

One of the buttons behind a row with `StyledSwipeActions`.

**`StyledSwipeAction(…)`**

- `required String label`: What it does, in one or two words.
- `Widget? icon`: What is above the `label`, usually an `Icon`.
- `bool isDestructiveAction = false`: Whether nobody can undo it, such as "Delete". Then it has the color of an error, and a full swipe takes the row away.
- `Style? style`: What it looks like, on top of `StyledThemeData.swipeAction`. It is also in the state `WidgetState.pressed` while somebody only has to let go of the row for it.
- `required VoidCallback onPressed`: Called for a tap or a full swipe.
