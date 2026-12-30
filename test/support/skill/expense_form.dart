import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'expenses_page.dart';

class ExpenseForm extends StatefulWidget {
  const ExpenseForm({super.key});

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  final form = GlobalKey<RawFormState>();
  String? name;
  double? amount;
  int day = 3;
  bool isShared = false;

  @override
  Widget build(BuildContext context) => RawForm(
    key: form,
    onSubmitted: () => Navigator.pop(
      context,
      Expense(name!, amount!, day: day, isShared: isShared),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        StyledTextField(
          labelText: 'What it was for',
          autofocus: true,
          textInputAction: TextInputAction.next,
          validator: (name) => name!.trim().isEmpty ? 'It needs a name.' : null,
          onSaved: (name) => this.name = name!.trim(),
        ),
        // Whatever isn't a text goes into a RawFormField.
        RawFormField<double>(
          validator: (amount) => amount == null ? 'How much was it?' : null,
          onSaved: (amount) => this.amount = amount,
          builder: (field) => StyledNumberField(
            labelText: 'Amount',
            prefixText: '€',
            min: 0,
            fractionDigits: 2,
            value: field.value,
            onChanged: field.didChange,
            errorText: field.errorText,
          ),
        ),
        StyledSelect(
          labelText: 'Day',
          options: days,
          value: day,
          onChanged: (day) => setState(() => this.day = day),
        ),
        StyledCheckbox(
          value: isShared,
          onChanged: (isShared) => setState(() => this.isShared = isShared),
          label: const Text('Share it with the others'),
        ),
        StyledButton(
          onPressed: () => form.currentState!.submit(),
          child: const Text('Add'),
        ),
      ],
    ),
  );
}
