# Reorderable list

## `StyledReorderableList`

A list that somebody can put in another order.

```dart
StyledReorderableList<Stop>(
  items: stops,
  labelOf: (stop) => stop.name,
  onReorder: (from, to) =>
      setState(() => stops.insert(to, stops.removeAt(from))),
  itemBuilder: (context, stop, grip) => Row(
    children: [Expanded(child: Text(stop.name)), grip],
  ),
)
```

A finger or a mouse moves an item by its `grip`. If there is none in an
item, a mouse can take it anywhere. A finger can do that, too, after a long
press. For the keyboard, it is the alt key and an arrow, while something in
the item has the focus.

All of it is as high as its items. If it is in something that scrolls, then
that goes along with an item that somebody moves to its edge.

An item can be another object than before, for example because its task is
done now. It is still the same one if it has the same label, or if it is in
the same place.

**`StyledReorderableList(…)`**

- `Style? itemStyle`: What each item looks like, on top of `StyledThemeData.reorderableItem`. While somebody moves it, it is in the state `WidgetState.dragged`. Its `Style.margin` is the space between the items.
- `required List<T> items`: What is in the list.
- `required String Function(T item) labelOf`: What a screen reader calls an item.
- `required void Function(int from, int to)? onReorder`: Called with the old and the new place of an item that somebody has moved. The first place is 0, and the new one is that without the item itself. If this is null, nobody can move anything, and there are no grips.
- `required Widget Function(BuildContext context, T item, Widget grip) itemBuilder`: Builds what is in an item. The `grip` belongs somewhere in there, usually at the end.
