import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'expenses_page.dart' show Expense, euros;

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
