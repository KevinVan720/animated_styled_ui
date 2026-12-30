# Disclosure

## `StyledDisclosure`

A title that opens what is below it, such as a question with its answer.

```dart
StyledDisclosure(
  title: 'How do I get there?',
  child: const Text('Take the bus to the market.'),
)
```

It keeps track of whether it is open. If you want to do that yourself, set
`expanded`, and change it in `onExpansionChanged`.

Several of them belong into a `StyledAccordion`.

With a `style`, it becomes a card:

```dart
style: const Style(
  color: Color(0xFFF4F4F5),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  ),
  selected: Style(color: Color(0xFFE0E7FF)),
)
```

**`StyledDisclosure(…)`**

- `required String title`: The title.
- `Widget? leading`: What is before the title, such as an `Icon`.
- `Widget? trailing`: What is at the end of the title. Without it, this is an arrow. While it is open, it is upside down.
- `Object? value`: What a `StyledAccordion` calls it in `StyledAccordion.expanded`. Without one, this is its `key`, or else its place in there, from 0.
- `bool enabled = true`: Whether somebody can open and close it.
- `bool? expanded`: Whether it is open. Without this, it keeps track of that. In a `StyledAccordion`, that one does.
- `bool initiallyExpanded = false`: Whether it is open at the start, if there is no `expanded`.
- `ValueChanged<bool>? onExpansionChanged`: Called after somebody has opened or closed it.
- `int? headingLevel`: Which level the title has in the outline of a page, from 1 to 6. A screen reader in a browser says it.
- `Style? style`: What the box around the title and the content looks like, on top of `StyledThemeData.disclosure`. While it is open, this and the `titleStyle` are in the state `WidgetState.selected`.
- `Style? titleStyle`: What the title looks like, on top of `StyledThemeData.disclosureTitle`.
- `Style? bodyStyle`: What the box around the content looks like, on top of `StyledThemeData.disclosureBody`. Its `Style.hidden` says how it opens and closes.
- `FocusNode? focusNode`: Lets you give the title the focus.
- `bool autofocus = false`: Whether the title has the focus at the start.
- `required Widget child`: What is below the title. It is built when it opens for the first time. After that, it keeps its state while it is closed, such as the text in a field.

See also [`StyledAccordion`](accordion.md).
