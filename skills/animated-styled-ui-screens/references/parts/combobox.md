# Combobox

## `StyledCombobox`

A text field with a list of options, which gets shorter while somebody
types.

```dart
StyledCombobox(
  labelText: 'City',
  options: const {'lim': 'Lima', 'lis': 'Lisbon', 'osl': 'Oslo'},
  value: city,
  onChanged: (city) => setState(() => this.city = city),
)
```

If only a server knows all options, give it a `search`. While it waits for
an answer, it shows a spinner, and if there is none, a way to try again.
Then the `options` are only what there is to see before somebody types:

```dart
StyledCombobox(
  labelText: 'Assigned to',
  options: {for (final person in team) person: person.name},
  search: (text) async => {
    for (final person in await server.findPeople(text)) person: person.name,
  },
  value: person,
  onChanged: (person) => setState(() => this.person = person),
)
```

If somebody types something else and leaves the field, it goes back to the
chosen option. For a text that can be anything, use a `StyledTextField`. For
a few options, a `StyledSelect` needs no keyboard.

In a form, put it in a `RawFormField`, like a `StyledSelect`.

It is as wide as it can be. With `Style.width`, you can limit that. In a
`Row`, put it in an `Expanded`.

**`StyledCombobox(…)`**

- `Map<T, String> options = const {}`: The options, and what each one is called. With a `search`, these are the ones to see before somebody types, such as the last ones that somebody has chosen.
- `Future<Map<T, String>> Function(String text)? search`: Finds the options for a text on a server, and what each one is called. This is called after somebody has stopped typing for a moment.
- `required T? value`: The chosen option, or null.
- `required ValueChanged<T?>? onChanged`: Called when somebody chooses an option, or with null when somebody clears the field. Without it, the field is disabled.
- `bool Function(T option)? isOptionEnabled`: Whether somebody can choose an option. Without it, that is always so.
- `Widget Function(BuildContext context, T option)? itemBuilder`: Builds what is in the row of an option, if that is more than its text.
- `String? labelText`: What the field is about. It is above the box.
- `String? hintText`: What is in the field while it is empty.
- `String? helperText`: What helps to choose. It is below the box.
- `String? errorText`: What is wrong. Then this replaces the `helperText`.
- `bool required = false`: Whether something has to be chosen. Then the label has an asterisk, and a screen reader says it.
- `Widget? leading`: What is at the start of the box, such as an `Icon`.
- `bool autofocus = false`: Whether the field has the focus at the start. This also opens its list.
- `Style? style`: What the box around the text looks like, on top of `StyledThemeData.textField`. Its `Style.textStyle` is that of the text.
- `Style? hintStyle`: What the hint looks like, on top of `StyledThemeData.fieldHint`. A list without any options says so in the same letters.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. If a `search` fails, the list says so in the same letters.
- `Style? buttonStyle`: What the cross that clears the field looks like, and the arrow that opens the list, on top of `StyledThemeData.innerButton`.
- `Style? menuStyle`: What the box around the options looks like, on top of `StyledThemeData.menu`. Its `Style.hidden` says how it opens. With a `Style.maxHeight`, a long list scrolls earlier or later.
- `Style? itemStyle`: What each option looks like, on top of `StyledThemeData.menuItem`. The chosen one is in the state `WidgetState.selected`, and the one that the enter key takes is in the state `WidgetState.focused`.
- `String? semanticLabel`: What a screen reader calls the field, if there is no `labelText`.
- `FocusNode? focusNode`: Lets you give the field the focus.

See also [`StyledTextField`](text-field.md), [`StyledSelect`](select.md), [`RawFormField`](../raw.md#rawformfield).
