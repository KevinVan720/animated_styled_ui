# Refresh indicator

## `StyledRefreshIndicator`

Loads something again when somebody pulls it down at its top.

```dart
StyledRefreshIndicator(
  onRefresh: loadMessages,
  child: ListView(children: messages),
)
```

While a finger pulls, a ring comes down and fills. As soon as it is full,
the finger can let go. Then the ring turns until everything is there.

A screen reader has an action for this. For a computer, where nobody pulls,
add a button or a shortcut: with a `GlobalKey`, it can call
`StyledRefreshIndicatorState.refresh`.

**`StyledRefreshIndicator(…)`**

- `Style? style`: What the box around the ring looks like, on top of `StyledThemeData.refreshIndicator`. If it is larger, the ring is, too.
- `required Future<void> Function()? onRefresh`: Loads everything again. The ring is there until this is done. Without it, nobody can pull.
- `required Widget child`: A list, or anything else that scrolls. Somebody can also pull it if all of it fits.

## `StyledRefreshIndicatorState`

Knows whether a `StyledRefreshIndicator` loads something.

- `bool get isRefreshing`: Whether something is loaded just now.
- `Future<void> refresh()`: Does the same as a pull. While something is loaded already, this does nothing.
