# Scroll behavior

## `StyledScrollBehavior`

How everything scrolls in a `StyledApp`.

On a computer, whatever scrolls has the `StyledThemeData.scrollbarThumb` of
the theme. On an Android phone, a list stretches a little when there is no
more of it.

This is how to change something about it:

```dart
StyledApp(
  // Then a mouse can also pull a list, like a finger.
  scrollBehavior: const StyledScrollBehavior().copyWith(
    dragDevices: PointerDeviceKind.values.toSet(),
  ),
  home: const HomePage(),
)
```

**`StyledScrollBehavior()`**

See also [`StyledApp`](app.md).
