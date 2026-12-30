# Around the pages

## A new app

What `flutter create` has made is for Material, so nothing of it stays:

- Replace all of `lib/main.dart`, and delete `test/widget_test.dart`.
- In the `pubspec.yaml`, take out `uses-material-design`, `cupertino_icons`, and also `material_ui` and `cupertino_ui`
  if they are there.

## More than one page

- **`Navigator.push`** with a `StyledPageRoute` opens a page. Its bar has a button to go back, and somebody can also
  swipe back. The escape key only closes what is in front of a page, such as a menu or a sheet.
- **`Navigator.pop(context, value)`** goes back, and gives the value to the page before, or to what has opened a sheet.
- **With a router**, each page is a `StyledPage`. It can have `morphs: true`, too.
- **In a shell**, a page opens inside of its part, so the bar or the rail stays there. The whole window is for what
  doesn't belong to any of them: use the navigator of the app for that, with
  `Navigator.of(context, rootNavigator: true)`.

## What pages share

If two pages show the same thing, neither of them owns it. A `ChangeNotifier` does, unless the app already has a package
for that:

```dart
/// What several pages show. It tells them when it changes.
class Trip extends ChangeNotifier {
  Trip([this._expenses = const []]);

  List<Expense> _expenses;
  List<Expense> get expenses => _expenses;

  double get spent => expenses.fold(0, (sum, expense) => sum + expense.amount);

  void add(Expense expense) {
    _expenses = [..._expenses, expense];
    notifyListeners();
  }
}

/// This is always as large as the last page has made it.
class SpentSoFar extends StatelessWidget {
  const SpentSoFar({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: trip,
    builder: (context, child) =>
        StyledStat(labelText: 'Spent so far', valueText: euros(trip.spent)),
  );
}
```

The app has one `Trip`, and gives it to its pages. So a test can give them another one, with long names or with nothing
in it.

## Dates and numbers

`RawWidgetsLocalizations.of(context)` writes them in the language of the device. In English:

| | |
| --- | --- |
| `formatMediumDate(date)` | Mar 5, 2026 |
| `formatFullDate(date)` | Thursday, March 5, 2026 |
| `formatShortMonthDay(date)` | Mar 5 |
| `formatMonthYear(date)` | March 2026 |
| `formatTimeOfDay(RawTimeOfDay(hour: 14, minute: 30))` | 2:30 PM |
| `formatDecimal(1234.5, fractionDigits: 2)` | 1,234.50 |
| `formatPercent(0.25)` | 25% |

For amounts of money, and for the words of the app in several languages, use the `intl` package.

## Lists and tables

- **Every row has a key** that belongs to its item, such as its id. Then a new row opens, one that is gone closes, and
  all others move to their places if somebody sorts them.
- **`headerText`** of a `StyledListSection` is above the box, and begins where the texts in it do. A
  `StyledSectionHeader` begins at the edge of the box. Use only one of them on a page.
- **A menu in a table** is a column of its own, with `label: 'Actions'`, an empty `textOf`, no `sortKey`, a small
  `width` and a `StyledMenuButton.icon` in its `cellBuilder`.
- **On a phone**, a table with more than three columns is hard to read. Show a `StyledListSection` there, with the most
  important thing as the title, and the rest in the second line.
