# Search field

## `StyledSearchField`

A field for what somebody looks for.

```dart
StyledSearchField(
  hintText: 'Search in 312 recipes',
  onChanged: (text) => setState(() => query = text),
  style: const Style(shape: StadiumBorder()),
)
```

As soon as there is a text in it, it has a cross that clears it. The escape
key does the same. If the field is empty, that key does what it does
elsewhere, such as closing a dialog.

It usually has no label: its icon and its hint say enough. If you need one,
put it in a `StyledField`.

It is as wide as it can be. With `Style.width`, you can limit that. In a
`Row`, put it in an `Expanded`.

**`StyledSearchField(…)`**

- `TextEditingController? controller`: Lets you read and change the text. Without one, the field has its own.
- `FocusNode? focusNode`: Lets you give the field the focus.
- `String? hintText`: What is in the field while it is empty. Without it, this is "Search" in the language of the app.
- `bool enabled = true`: Whether the field can be used.
- `bool autofocus = false`: Whether the field has the focus at the start.
- `ValueChanged<String>? onChanged`: Called with the text each time that somebody has changed or cleared it.
- `ValueChanged<String>? onSubmitted`: Called with the text for the enter key, or for the search key of a phone.
- `Style? style`: What the box around the text looks like, on top of `StyledThemeData.searchField`. Its `Style.textStyle` is that of the text.
- `Style? hintStyle`: What the hint looks like, on top of `StyledThemeData.fieldHint`.
- `Style? buttonStyle`: What the cross looks like, on top of `StyledThemeData.innerButton`.
- `String? semanticLabel`: What a screen reader calls the field, if that isn't the `hintText`.

See also [`StyledField`](field.md).
