# Hover card

## `StyledHoverCard`

Shows a little more about something while a mouse rests on it, for example
about a person whose name is in a text.

```dart
StyledHoverCard(
  builder: (context) => const Text('Designer in Toronto'),
  child: StyledButton.plain(
    onPressed: openProfile,
    child: const Text('Mara Chen'),
  ),
)
```

It also opens if the `child` gets the focus of the keyboard, or if a finger
stays on it for a while. The mouse can go on into the card. A tap beside it
or the escape key closes it.

Not everybody finds such a card, so what is in it should also be somewhere
else, such as on the page that the `child` opens. And nothing in it gets the
focus of the keyboard. For something to type in, a `StyledPopover` is better,
which also stays when the mouse goes away.

**`StyledHoverCard(…)`**

- `required WidgetBuilder builder`: Builds what is in the card. A button in there can close the card with `MenuController.maybeOf(context)?.close()`.
- `RawPopoverPlacement placement = const RawPopoverPlacement(gap: 6, matchAnchorWidth: false)`: Where the card opens, if there is enough space.
- `Style? style`: What the card looks like, on top of `StyledThemeData.hoverCard`. Its `Style.hidden` says how it opens.
- `String? semanticLabel`: What a screen reader calls the card.
- `required Widget child`: What the card is about.

See also [`StyledButton`](button.md), [`StyledPopover`](popover.md), [`RawPopoverPlacement`](../raw.md#rawpopoverplacement).
