# Accordion

## `StyledAccordion`

Titles that open what is below them, such as questions with their answers.

```dart
StyledAccordion(
  children: const [
    StyledDisclosure(
      title: 'What does it cost?',
      child: Text('Nothing.'),
    ),
    StyledDisclosure(title: 'Who made it?', child: Text('We did.')),
  ],
)
```

It keeps track of what is open. If you want to do that yourself, set
`expanded`, and change it in `onExpansionChanged`.

With an `itemStyle`, each of them becomes a card:

```dart
itemStyle: const Style(
  margin: EdgeInsets.only(bottom: 8),
  color: Color(0xFFF4F4F5),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  ),
  selected: Style(color: Color(0xFFE0E7FF)),
)
```

**`StyledAccordion(…)`**

- `required List<StyledDisclosure> children`: The titles with what is below them.
- `bool multiple = false`: Whether several of them can be open at once. Otherwise, opening one closes the other one.
- `bool collapsible = true`: Whether somebody can close the last one that is open.
- `Set<Object>? expanded`: What is open: the `StyledDisclosure.value` of each. If it has none, this is its key, or else its place from 0. Without this, the accordion keeps track of that.
- `Set<Object> initiallyExpanded = const {}`: What is open at the start, if there is no `expanded`.
- `ValueChanged<Set<Object>>? onExpansionChanged`: Called with everything that is open after somebody has opened or closed something.
- `Widget? trailing`: What is at the end of each title. Without it, this is an arrow. While something is open, it is upside down.
- `int? headingLevel`: Which level the titles have in the outline of a page, from 1 to 6. A screen reader in a browser says it.
- `Style? style`: What the box around all of them looks like, on top of `StyledThemeData.accordion`.
- `Style? itemStyle`: What the box around each title and its content looks like, on top of `StyledThemeData.disclosure`. While it is open, this and the `titleStyle` are in the state `WidgetState.selected`.
- `Style? titleStyle`: What the titles look like, on top of `StyledThemeData.disclosureTitle`.
- `Style? bodyStyle`: What the box around each content looks like, on top of `StyledThemeData.disclosureBody`.

See also [`StyledDisclosure`](disclosure.md).
