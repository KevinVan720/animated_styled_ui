# Page route

## `StyledPageRoute`

A new page in front of the one that is open.

```dart
Navigator.push(
  context,
  StyledPageRoute(builder: (context) => const SettingsPage()),
)
```

The `Style.hidden` of `StyledThemeData.page` says how it opens and closes.
On an iPhone, a finger can also push it away to the side.

**`StyledPageRoute(…)`**

- `required builder`: as in Flutter's `PageRoute`
- `settings`: as in Flutter's `PageRoute`
- `fullscreenDialog`: as in Flutter's `PageRoute`
- `maintainState`: as in Flutter's `PageRoute`
- `allowSnapshotting`: as in Flutter's `PageRoute`
- `requestFocus`: as in Flutter's `PageRoute`
- `bool morphs = false`: Whether the page grows out of what somebody has just pressed, such as a card, and goes back into that when it closes. See `showStyledDialog`. `StyledThemeData.popupsMorph` has nothing to do with this.

## `StyledPage`

The same for a `Router`, such as the one of `go_router`.

```dart
GoRoute(
  path: '/settings',
  pageBuilder: (context, state) => StyledPage(
    key: state.pageKey,
    child: const SettingsPage(),
  ),
)
```

**`StyledPage(…)`**

- `name`: as in Flutter's `Page`
- `arguments`: as in Flutter's `Page`
- `restorationId`: as in Flutter's `Page`
- `canPop`: as in Flutter's `Page`
- `onPopInvoked`: as in Flutter's `Page`
- `bool fullscreenDialog = false`: Whether it is a dialog that takes the whole screen. On an iPhone, no finger can push that away.
- `bool maintainState = true`: Whether it keeps its state while another page is in front of it.
- `bool morphs = false`: The same as `StyledPageRoute.morphs`.
- `required Widget child`: What is on the page.

See also [`showStyledDialog`](dialog.md).
