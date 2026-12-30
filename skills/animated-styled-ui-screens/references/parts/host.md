# Host

## `StyledHost`

Everything that is below the pages of an app: its theme, its color and the
style of its texts.

A `StyledApp` has one already. In any other app, it goes into the `builder`:

```dart
MaterialApp(
  builder: (context, child) => StyledHost(
    theme: const StyledThemeData(accentColor: Color(0xFF4F46E5)),
    child: child!,
  ),
  home: const HomePage(),
)
```

If the theme changes, or if it gets dark, everything moves to its new look.

**`StyledHost(…)`**

- `StyledThemeData? theme`: What the app looks like.
- `StyledThemeData? darkTheme`: What is different about it in the dark. This goes on top of the `theme`. Without colors for its pages, an app is black and white, and it turns dark by itself.
- `Brightness? brightness`: Whether the app is light or dark. Without this, it is what somebody has chosen for their device.
- `required Widget child`: The app.

See also [`StyledApp`](app.md).
