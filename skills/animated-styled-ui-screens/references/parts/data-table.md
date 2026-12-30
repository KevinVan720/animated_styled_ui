# Data table

## `StyledDataTable`

Many rows with the same columns that somebody can sort, open and select.

```dart
StyledDataTable<Task>(
  semanticLabel: 'Tasks',
  rows: tasks,
  rowId: (task) => task.id,
  pageSize: 50,
  onRowPressed: open,
  selected: selected,
  onSelectedChanged: (ids) => setState(() => selected = ids),
  columns: [
    StyledDataColumn(
      label: 'Title',
      flex: 2,
      textOf: (task) => task.title,
      sortKey: (task) => task.title,
    ),
    StyledDataColumn(
      label: 'Hours',
      isNumeric: true,
      textOf: (task) => '${task.hours}',
      sortKey: (task) => task.hours,
    ),
  ],
)
```

A tap on the name of a column sorts by it, another one turns that around,
and the third one goes back to the order of the `rows`. Then the rows move
to their new places. The table remembers that itself, and which page is
open. With `sort` and `page`, an app can decide how it starts, or change it
later.

With the keyboard, all rows are one stop, and the arrow keys go from one to
the next. Enter opens a row, and the space key selects it. With Shift, that
selects everything since the last one, too.

With a `detailBuilder`, there can be more in a row than its cells show.

It is as wide as the space that it gets, and scrolls like a `StyledTable`.
Every row of a page is built at once. So with more than a hundred of them,
give it a `pageSize`.

**`StyledDataTable(…)`**

- `required List<T> rows`: Everything that is in the table, in the order without any sorting.
- `Object Function(T row)? rowId`: What is still the same for a row after a change, such as its number in a database. Without this, it is the row itself.
- `required List<StyledDataColumn<T>> columns`: What each row has, from the start to the end.
- `Set<Object>? selected`: The `rowId`s of the rows that are selected. With this, every row has a checkbox, and the header has one for the whole page.
- `ValueChanged<Set<Object>>? onSelectedChanged`: Called with the new `selected` ones. Without it, nobody can change them.
- `ValueChanged<T>? onRowPressed`: What a tap on a row does, such as opening it. Without this, it selects the row, if that is possible.
- `Widget? Function(BuildContext context, T row)? detailBuilder`: Builds what is inside a row, such as everything that needs no column. Then the row has an arrow at its start that opens this below the cells. For a row with nothing inside, this is null.

  ```dart
  detailBuilder: (context, task) =>
      task.notes.isEmpty ? null : Text(task.notes),
  ```

  The arrow keys to the end and to the start of a line do the same. A tap on the row does it too, if the row does nothing else. What is open stays open if somebody sorts the rows or goes to another page.
- `StyledDataSort? sort`: What the rows are sorted by at first. Without this, they have the order of the `rows`. If this changes later, the table follows. Until then, it stays as somebody has sorted it, also if that column gets another place.
- `ValueChanged<StyledDataSort?>? onSortChanged`: Called when somebody has sorted the rows, for example to save that. With null, they have the order of the `rows` again.
- `int? pageSize`: How many rows there are at once. If there are more, somebody can go from page to page.
- `int page = 0`: Which page is open at first. The first one is 0. If this changes later, the table follows, as with `sort`.
- `ValueChanged<int>? onPageChanged`: Called when somebody has gone to another page. Whoever sorts the rows is on the first one again.
- `String? emptyText`: What it says if there are no rows. Otherwise, that is "No results" in the language of the app.
- `String? semanticLabel`: What a screen reader calls the table.
- `Style? style`: What the box around the table looks like, on top of `StyledThemeData.table`.
- `Style? headerStyle`: What the row with the names of the columns looks like, on top of `StyledThemeData.tableHeader`. Its styles for `Style.hovered`, `Style.pressed` and `Style.focused` are for a single name, and `Style.selected` is the one that the rows are sorted by.
- `Style? rowStyle`: What every other row looks like, on top of `StyledThemeData.tableRow`.

## `StyledDataColumn`

A column of a `StyledDataTable` with rows of type `T`.

**`StyledDataColumn(…)`**

- `required String label`: Its name, which is in the header. If other columns come or go, the table also knows it by that.
- `required String Function(T row) textOf`: The text that a row has in this column. The one in the first column is also what a screen reader calls the checkbox of the row.
- `Widget Function(BuildContext context, T row)? cellBuilder`: Builds something else than that text, such as a tag.
- `Comparable<Object?>? Function(T row)? sortKey`: What the rows are sorted by if somebody taps on the `label`, such as a number or a date. Without this, nobody can sort by this column. Rows without a key, for which this is null, are always the last ones.
- `double? width`: How wide it is. If somebody has larger letters on their device, it is wider by as much. Without this, it gets a share of the space that the others leave.
- `double flex = 1`: How large that share is.
- `bool isNumeric = false`: Whether it has numbers. Then they are at the end, so that the same digits are below each other.
- `AlignmentGeometry? alignment`: Where its cells and its name are, if not at the start.

## `StyledDataSort`

What the rows of a `StyledDataTable` are sorted by.

**`StyledDataSort(…)`**

- `int column`: Which of the `StyledDataTable.columns` it is now. The first one is 0. If not all of them are always there, save the label of the column instead of this.
- `bool isDescending = false`: Whether the largest one is at the top, or the last one of the alphabet.

See also [`StyledTable`](table.md).
