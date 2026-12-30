# Multi select

## `StyledMultiSelect`

A text field for more than one option. The chosen ones are in it as tags,
each with a cross that removes it.

```dart
StyledMultiSelect(
  labelText: 'Labels',
  options: const {'bug': 'Bug', 'docs': 'Docs', 'idea': 'Idea'},
  values: labels,
  onChanged: (labels) => setState(() => this.labels = labels),
)
```

Its list stays open, so that somebody can go on. The chosen options have a
check mark there, and a second tap takes one back. In the empty field, the
backspace key removes the last tag.

If somebody can also write what is not in the list, such as a new label or
an email address, give it an `onCreate`:

```dart
StyledMultiSelect(
  labelText: 'Invite',
  values: addresses,
  onChanged: (addresses) => setState(() => this.addresses = addresses),
  onCreate: (text) => text.contains('@') ? text : null,
)
```

If only a server knows all options, give it a `search`, like a
`StyledCombobox`.

For a few options that can all be on the page, use a `StyledCheckboxGroup`.
For only one of them, use a `StyledSelect` or a `StyledCombobox`.

In a form, put it in a `RawFormField`, like a `StyledSelect`.

It is as wide as it can be. With `Style.width`, you can limit that. In a
`Row`, put it in an `Expanded`.

**`StyledMultiSelect(…)`**

- `Map<T, String> options = const {}`: The options, and what each one is called. With a `search`, these are the ones to see before somebody types. The chosen ones have to be in there, too, so that they have a name.
- `Future<Map<T, String>> Function(String text)? search`: Finds the options for a text on a server, and what each one is called. This is called after somebody has stopped typing for a moment.
- `required Set<T> values`: The chosen options. Their tags are in the same order.
- `required ValueChanged<Set<T>>? onChanged`: Called with all chosen options when somebody chooses or removes one. Without it, the field is disabled.
- `T? Function(String text)? onCreate`: Makes a value of a text that is not in the list, or returns null if that is not possible. The enter key and a comma end a text. The tag has the same text, until the `options` have another name for it.
- `int? maxValues`: How many options somebody can choose. Then nobody can choose any others until one of them is gone.
- `bool Function(T option)? isOptionEnabled`: Whether somebody can choose or remove an option. Without it, that is always so.
- `Widget Function(BuildContext context, T option)? itemBuilder`: Builds what is in the row of an option, if that is more than its text.
- `String? labelText`: What the field is about. It is above the box.
- `String? hintText`: What is in the field while nothing is chosen.
- `String? helperText`: What helps to choose. It is below the box.
- `String? errorText`: What is wrong. Then this replaces the `helperText`.
- `bool required = false`: Whether something has to be chosen. Then the label has an asterisk, and a screen reader says it.
- `Widget? leading`: What is at the start of the box, such as an `Icon`.
- `bool autofocus = false`: Whether the field has the focus at the start. This also opens its list.
- `Style? style`: What the box around the tags looks like, on top of `StyledThemeData.textField`. Its `Style.textStyle` is that of the text.
- `Style? hintStyle`: What the hint looks like, on top of `StyledThemeData.fieldHint`. A list without any options says so in the same letters.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. If a `search` fails, the list says so in the same letters.
- `Style? tagStyle`: What each tag looks like, on top of `StyledThemeData.tag`. The one that a key would remove is in the state `WidgetState.focused`.
- `Style? buttonStyle`: What the crosses in the tags and the arrow that opens the list look like, on top of `StyledThemeData.innerButton`.
- `Style? menuStyle`: What the box around the options looks like, on top of `StyledThemeData.menu`. Its `Style.hidden` says how it opens. With a `Style.maxHeight`, a long list scrolls earlier or later.
- `Style? itemStyle`: What each option looks like, on top of `StyledThemeData.menuItem`. The chosen ones are in the state `WidgetState.selected`, and the one that the enter key takes is in the state `WidgetState.focused`.
- `String? semanticLabel`: What a screen reader calls the field, if there is no `labelText`.
- `FocusNode? focusNode`: Lets you give the field the focus.

See also [`StyledCombobox`](combobox.md), [`StyledCheckboxGroup`](checkbox-group.md), [`StyledSelect`](select.md), [`RawFormField`](../raw.md#rawformfield).
