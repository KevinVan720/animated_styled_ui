# Animated rows

## `StyledAnimatedRows`

Some rows below each other that show what has changed about them. A new one
opens its place and comes, one that is gone closes it again, and all others
move over.

```dart
StyledAnimatedRows<Task>(
  items: tasks,
  keyOf: (task) => task.id,
  spacing: 8,
  itemBuilder: (context, task) => StyledListTile(title: Text(task.name)),
)
```

It only needs the new list. If somebody changes that while the rows still
move, all of them go on from where they are.

A row can have anything in it. What somebody has typed into a field there
stays in it, wherever the row goes. If a row with the focus goes away, the
one after it gets the focus.

All rows are built, also those that nobody can see. So this is for some
hundred of them, and not for thousands.

**`StyledAnimatedRows(…)`**

- `required List<T> items`: What there is a row for. All of them have to be different.
- `required Widget Function(BuildContext context, T item) itemBuilder`: Builds what is in the row of an item. While a row goes away, this is called with the last item that it had.
- `Object? Function(T item)? keyOf`: What stays the same if there is another object for an item, such as its number. Without this, it is the item itself.
- `double spacing = 0`: The space between two rows.
- `Style? style`: What the box around each row looks like, on top of `StyledThemeData.animatedRow`. Its `Style.hidden` is where a new row comes from, and where one goes that is gone. Its `Style.motion` is also how the rows get to their places.

See also [`StyledListTile`](list-tile.md).
