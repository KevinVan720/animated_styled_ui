# Kbd

## `StyledKbd`

A key of a keyboard, such as in a help or beside an item of a menu.

```dart
const StyledKbd('Esc')
```

With `StyledKbd.shortcut`, there is a box for each key of a shortcut, in the
order and with the names or symbols of the device. A screen reader says all
of it at once.

```dart
const StyledKbd.shortcut(
  SingleActivator(LogicalKeyboardKey.keyS, control: true),
)
```

**`StyledKbd(…)`**

- `String label`: What is on the key.
- `Style? style`: What each key looks like, on top of `StyledThemeData.kbd`.

**`StyledKbd.shortcut(…)`**: Creates all keys of a `shortcut`.

- `MenuSerializableShortcut shortcut`: The keys to press together.
- `style`: as in `StyledKbd`
