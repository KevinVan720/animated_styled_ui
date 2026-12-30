# Status view

## `StyledStatusView`

Says that something loads or has failed, in the place where it will be.

```dart
switch (photos) {
  Loading() => const StyledStatusView.loading(),
  Failed() => StyledStatusView.error(
    title: 'The photos could not be loaded',
    message: 'Please check your connection.',
    onRetry: load,
  ),
  Loaded(:final all) => StyledStatusView.content(child: PhotoGrid(all)),
}
```

One of them fades into the next one, and its place gets as large as that.
This also works for the `StyledStatusView.content`, so nothing jumps when it
is finally there. A screen reader says at once what has happened.

For a list with nothing in it, there is a `StyledEmptyState`. For a smaller
part of something, use a `StyledProgressRing` or a `StyledSkeleton`.

**`StyledStatusView(…)`**

- `Widget? icon`: What is above the title, such as an `Icon`. For an error, there is already one.
- `required String title`: What has happened.
- `String? message`: Why that is, or what somebody can do about it.
- `List<Widget> actions = const []`: More buttons below the texts.
- `Style? style`: What the box around all of that looks like, on top of `StyledThemeData.emptyState`.
- `Style? titleStyle`: What the title looks like, on top of `StyledThemeData.emptyStateTitle`.

**`StyledStatusView.loading(…)`**: Says that it loads, with a `StyledProgressRing`.

Without a `title`, a screen reader says "Loading" in its own language.

- `String? title`: What has happened.
- `message`, `actions`, `style`, `titleStyle`: as in `StyledStatusView`

**`StyledStatusView.error(…)`**: Says that something went wrong. It is in the state `WidgetState.error`.

- `VoidCallback? onRetry`: Called by a button that says "Try again" in the language of the app. Without it, there is no such button.
- `icon`, `title`, `message`, `actions`, `style`, `titleStyle`: as in `StyledStatusView`

**`StyledStatusView.content(…)`**: Shows what has loaded.

- `required Widget child`: What has loaded.

See also [`StyledEmptyState`](empty-state.md), [`StyledProgressRing`](progress-ring.md), [`StyledSkeleton`](skeleton.md).
