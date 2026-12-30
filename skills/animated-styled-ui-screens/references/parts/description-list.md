# Description list

## `StyledDescriptionList`

Names with what belongs to them, such as the facts about an order.

```dart
StyledDescriptionList(
  items: const [
    StyledDescription(term: 'Room', description: Text('Hall')),
    StyledDescription(term: 'Day', description: Text('Monday')),
  ],
)
```

On a small screen or with large letters, each description is below its name
instead of beside it. A screen reader reads both together.

An item that is new opens, and one that is gone closes. If the name of one
can change while the list is shown, give it a `StyledDescription.key`.

**`StyledDescriptionList(…)`**

- `Axis? direction`: Whether each description is beside its name, or below it with `Axis.vertical`. With null, this depends on the space.
- `Style? termStyle`: What the names look like, on top of `StyledThemeData.descriptionTerm`.
- `Style? descriptionStyle`: What the descriptions look like, on top of `StyledThemeData.description`.
- `required List<StyledDescription> items`: What there is to say.

## `StyledDescription`

One of the facts in a `StyledDescriptionList`.

**`StyledDescription(…)`**

- `required String term`: The name.
- `required Widget description`: What belongs to it, such as a `Text` or a link. On a touch screen, there is more space around a link, so that a finger doesn't miss it.
