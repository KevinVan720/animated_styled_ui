# Table

## `StyledTable`

Some rows with the same columns, such as the prices of a few things.

```dart
StyledTable(
  semanticLabel: 'Shopping list',
  columns: const [
    StyledTableColumn(label: 'Item', flex: 2),
    StyledTableColumn(label: 'Amount', isNumeric: true),
  ],
  rows: [
    for (final item in items) [Text(item.name), Text('${item.amount}')],
  ],
)
```

It is as wide as the space that it gets. If that is less than its columns
need, for example on a phone or with large letters, somebody can scroll all
of it to the side. In a box that is too low, the rows scroll below the
header.

If rows can come and go, give the first cell of each a `Widget.key`. Then a
new row opens, and one that is gone closes where it was.

All rows are built at once. For many of them, or if somebody should be able
to sort or select them, use a `StyledDataTable`.

**`StyledTable(…)`**

- `required List<StyledTableColumn> columns`: What each row has, from the start to the end.
- `required List<List<Widget>> rows`: The cells of each row, one for each of the `columns`.
- `String? semanticLabel`: What a screen reader calls the table.
- `Style? style`: What the box around the table looks like, on top of `StyledThemeData.table`.
- `Style? headerStyle`: What the row with the names of the columns looks like, on top of `StyledThemeData.tableHeader`.
- `Style? rowStyle`: What every other row looks like, on top of `StyledThemeData.tableRow`.

## `StyledTableColumn`

A column of a `StyledTable`.

**`StyledTableColumn(…)`**

- `required String label`: Its name, which is in the header.
- `double? width`: How wide it is. If somebody has larger letters on their device, it is wider by as much. Without this, it gets a share of the space that the others leave.
- `double flex = 1`: How large that share is.
- `bool isNumeric = false`: Whether it has numbers. Then they are at the end, so that the same digits are below each other.
- `AlignmentGeometry? alignment`: Where its cells and its name are, if not at the start.

See also [`StyledDataTable`](data-table.md).
