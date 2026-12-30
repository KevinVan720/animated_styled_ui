# Forms

A form is a `RawForm` around the fields. When somebody submits it, each field that is wrong says so. The first one of
them gets the focus and is scrolled into view, and a screen reader says how many there are.

This is the one in the sheet of the example page. `Navigator.pop` gives the page what somebody has filled in:

```dart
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
```

- **Texts** have a `validator` and an `onSaved` themselves: `StyledTextField`, `StyledPasswordField` and
  `StyledOtpField`.
- **Everything else** goes into a `RawFormField`: a `StyledSelect`, a `StyledRadioGroup`, and the fields for numbers,
  dates and times show the `errorText` themselves. What can't be wrong, such as the day above, doesn't need one.
- **A checkbox, a switch or a slider** can't show an error. Put a `StyledField` around it:

```dart
RawFormField<bool>(
  initialValue: false,
  validator: (isSure) => isSure! ? null : 'Please check this first.',
  builder: (field) => StyledField(
    errorText: field.errorText,
    child: StyledCheckbox(
      value: field.value,
      onChanged: field.didChange,
      label: const Text('They know that I invite them'),
    ),
  ),
),
```

## While it is sent

```dart
Future<void> _send() async {
  // The enter key can send it, too.
  if (isSending) return;
  setState(() => isSending = true);
  final error = await widget.invite(email, role);
  if (!mounted) return;
  setState(() {
    isSending = false;
    emailError = error;
  });
  if (error != null) {
    // Now, the validator of the email says what is wrong. So the form shows
    // it, and goes there.
    form.currentState!.submit();
    return;
  }
  showStyledToast(
    context: context,
    message: '$email gets an invitation.',
    tone: StyledTone.success,
  );
}
```

While the button is `busy`, a line runs around in it, and nobody can press it again. It keeps the focus. Without an
`onPressed`, it would lose that, and a second press of the enter key would go to something else:

```dart
StyledButton(
  busy: isSending,
  onPressed: () => form.currentState!.submit(),
  child: const Text('Invite'),
),
```

What only the server knows, such as that somebody is already there, is also what the `validator` of the field says. So
`submit` shows it and goes to the field, and it is gone as soon as somebody types:

```dart
StyledTextField(
  labelText: 'Email',
  hintText: 'name@example.com',
  keyboardType: TextInputType.emailAddress,
  autofillHints: const [AutofillHints.email],
  textInputAction: TextInputAction.next,
  // The answer is about what was sent, so nobody changes that until then.
  readOnly: isSending,
  onChanged: (_) => emailError = null,
  validator: (email) =>
      email!.contains('@') ? emailError : 'An email has an @ in it.',
  onSaved: (email) => this.email = email!.trim(),
),
```

- **The enter key** goes to the next field if this one has `textInputAction: TextInputAction.next`. The last text can
  send the form, with `onSubmitted: (_) => form.currentState!.submit()`.
- **If the whole thing fails**, put a `StyledBanner` with a `StyledTone.error` above the button. All that somebody has
  typed stays there.

## How it looks

- One column, at most 640 wide, with 16 between the fields. Only two short ones that belong together are side by side,
  such as a zip code and a city, and each of them in an `Expanded`. Their labels also have to fit with letters at 200 %.
- Every field has a `labelText`. A `hintText` is only an example, because it is gone as soon as somebody types.
- Say what a field needs before it is wrong, in its `helperText`.
- If most fields have to be filled in, don't mark those, but write "(optional)" into the label of the others.
- A long form has titles for its parts, or it is several pages with a `StyledStepProgress`.
- One filled button at the end. On a page, it can also be the `footer` of the `AppPage`, which stays above the keyboard.
- Settings that work at once are no form. They are rows with a `StyledSwitch` in a `StyledListSection`.
