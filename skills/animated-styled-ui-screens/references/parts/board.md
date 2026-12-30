# Board

## `StyledBoard`

Columns of cards that somebody can move from one to another, such as the
tasks of a team.

```dart
StyledBoard<Task>(
  columns: [
    for (final step in Step.values)
      RawBoardColumn(id: step, label: step.name, items: tasks[step]!),
  ],
  labelOf: (task) => task.name,
  itemBuilder: (context, task) => Text(task.name),
  onMove: (move) => setState(() {
    tasks[move.from.column]!.removeAt(move.from.index);
    tasks[move.to.column]!.insert(move.to.index, move.item);
  }),
)
```

A mouse takes a card at once, and a finger after a short moment. With the
keyboard, the arrow keys go from card to card. The space bar takes one, the
arrow keys move it, and the space bar puts it down again. A screen reader
also has an action for each column that the card can go to.

All columns are next to each other if there is enough space, and scroll to
the side otherwise. On a phone, one column takes most of the screen. The
board is as large as it can be, so it needs a height, for example in an
`Expanded` or in a `SizedBox`.

**`StyledBoard(…)`**

- `required List<RawBoardColumn<T>> columns`: The columns, with a name and their cards. There can also be a widget at the end of the name, such as a button for a new card, and one above the first card.
- `required String Function(T item) labelOf`: What a screen reader calls a card.
- `required Widget Function(BuildContext context, T item) itemBuilder`: Builds what is on a card. While somebody moves a card, there are two of it: the one that moves, and one in its place. So whatever can change on it should come from the app.
- `ValueChanged<RawBoardMove<T>>? onMove`: Called when somebody has put a card into another place. If the app doesn't change its `columns` then, the card goes back. If this is null, nobody can move any.
- `bool Function(RawBoardMove<T> move)? canMove`: Whether a card can go to a place. Without this, it can go everywhere.
- `Object Function(T item)? keyOf`: What a card is known by, if the app has another object for it after a change. No two cards of a board can have the same.
- `ValueChanged<T>? onActivate`: Called when somebody presses a card.
- `double columnWidth = 256`: How wide a column is if there isn't enough space for all of them. Otherwise, they share the space, but none is wider than one and a half times this.
- `EdgeInsetsGeometry padding = EdgeInsets.zero`: The space around the columns. It scrolls along with them.
- `ScrollController? controller`: Lets you scroll the board to the side.
- `Style? columnStyle`: What each column looks like, on top of `StyledThemeData.boardColumn`. While somebody holds a card over it, it is in the state `WidgetState.dragged`. Its `Style.padding` is the space around the cards, and scrolls with them. Its `Style.margin` is the space between the columns.
- `Style? headerStyle`: What the name of a column looks like, on top of `StyledThemeData.boardHeader`.
- `Style? itemStyle`: What each card looks like, on top of `StyledThemeData.boardItem`. While somebody moves it, it is in the state `WidgetState.dragged`. Its `Style.margin` is the space between the cards.
- `Style? slotStyle`: What the place looks like where a card would go, on top of `StyledThemeData.boardSlot`.
- `String? semanticLabel`: What a screen reader calls the board.

See also [`RawBoardColumn`](../raw.md#rawboardcolumn), [`RawBoardMove`](../raw.md#rawboardmove).
