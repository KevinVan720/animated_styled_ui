# List section

## `StyledListSection`

Some rows in a box, such as the settings for one thing.

```dart
StyledListSection(
  headerText: 'Network',
  footerText: 'Known networks are joined on their own.',
  children: [
    StyledListTile(
      title: const Text('Wi-Fi'),
      trailing: StyledSwitch(value: hasWifi, onChanged: setWifi),
    ),
    StyledListTile(
      title: const Text('Bluetooth'),
      showArrow: true,
      onPressed: openBluetooth,
    ),
  ],
)
```

If rows can come and go, give each of them a `Widget.key`. Then a new one
opens, and one that is gone closes where it was.

All rows are built at once. For a list with hundreds of them, use a
`ListView` with a `StyledListTile` for each.

**`StyledListSection(…)`**

- `String? headerText`: What the rows are about. It is above the box, and a screen reader can jump to it. For one with a button, use a `StyledSectionHeader` instead.
- `String? footerText`: What else there is to say about them. It is below the box.
- `Style? style`: What the box around the rows looks like, on top of `StyledThemeData.listSection`. The rows reach its edges and have its corners. With a `Style.padding`, they have their own.
- `Style? headerStyle`: What the `headerText` looks like, on top of `StyledThemeData.sectionHeader`.
- `Style? footerStyle`: What the `footerText` looks like, on top of `StyledThemeData.sectionFooter`.
- `Style? separatorStyle`: What the lines between the rows look like, on top of `StyledThemeData.separator`.
- `required List<Widget> children`: The rows, usually some `StyledListTile`s.

See also [`StyledListTile`](list-tile.md), [`StyledSwitch`](switch.md), [`StyledSectionHeader`](section-header.md).
