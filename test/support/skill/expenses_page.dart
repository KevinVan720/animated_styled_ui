import 'dart:math' show min;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'app_page.dart';
import 'expense_form.dart';
import 'lucide_icons.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  var expenses = const [
    Expense('Train to Porto', 64, day: 0),
    Expense('Dinner for four', 92.5, day: 1, isShared: true),
    Expense('Museum of tiles', 18, day: 2),
  ];

  Future<void> _add() async {
    // The button turns into the sheet, and the sheet back into the button.
    final expense = await showStyledBottomSheet<Expense>(
      context: context,
      title: 'New expense',
      morphs: true,
      builder: (context) => const ExpenseForm(),
    );
    if (expense == null || !mounted) return;
    setState(() => expenses = [...expenses, expense]);
  }

  void _delete(Expense expense) {
    final index = expenses.indexOf(expense);
    setState(() => expenses = [...expenses]..removeAt(index));
    showStyledToast(
      context: context,
      message: '“${expense.name}” is gone.',
      actionLabel: 'Undo',
      onAction: () {
        if (!mounted) return;
        final place = min(index, expenses.length);
        setState(() => expenses = [...expenses]..insert(place, expense));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = StyledSwap(
      value: expenses.isEmpty,
      builder: (context, isEmpty) => isEmpty
          ? StyledEmptyState(
              icon: const Icon(LucideIcons.receiptText),
              title: 'No expenses yet',
              message: 'What you pay for on this trip appears here.',
              actions: [
                StyledButton(
                  onPressed: _add,
                  child: const Text('Add an expense'),
                ),
              ],
            )
          : StyledListSection(
              children: [
                for (final expense in expenses)
                  StyledListTile(
                    key: ValueKey(expense), // So that it opens and closes.
                    title: Text(expense.name),
                    subtitle: Text(
                      '${days[expense.day]}${expense.isShared ? ', shared' : ''}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        Text(euros(expense.amount)),
                        StyledMenuButton.icon(
                          semanticLabel: 'More about ${expense.name}',
                          items: [
                            StyledMenuItem(
                              label: 'Delete',
                              icon: const Icon(LucideIcons.trash2),
                              isDestructiveAction: true,
                              onPressed: () => _delete(expense),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
    double sumOf(Iterable<Expense> some) =>
        some.fold(0, (sum, expense) => sum + expense.amount);
    final figures = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        StyledStat(
          labelText: 'Spent so far',
          valueText: euros(sumOf(expenses)),
          detailText: 'of €600',
        ),
        StyledCard(
          child: StyledBarChart(
            semanticLabel: 'Expenses of each day',
            labels: days.values.toList(),
            series: [
              StyledChartSeries(
                label: 'Euros',
                values: [
                  for (final day in days.keys)
                    sumOf(expenses.where((expense) => expense.day == day)),
                ],
              ),
            ],
            valueFormat: const RawChartValueFormat(prefix: '€'),
            height: 180,
          ),
        ),
      ],
    );
    return AppPage(
      title: 'Porto',
      floatingButton: StyledButton.floating(
        onPressed: _add,
        icon: const Icon(LucideIcons.plus),
        semanticLabel: 'New expense',
      ),
      aside: figures,
      child: list,
    );
  }
}

class Expense {
  const Expense(
    this.name,
    this.amount, {
    required this.day,
    this.isShared = false,
  });

  final String name;
  final double amount;
  final int day;
  final bool isShared;
}

const days = {0: 'Mon', 1: 'Tue', 2: 'Wed', 3: 'Thu', 4: 'Fri'};

String euros(double amount) => '€${amount.toStringAsFixed(2)}';
