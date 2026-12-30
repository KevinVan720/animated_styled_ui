# Popover

## `StyledPopover`

A button that opens a small surface beside it, for anything that is too much
for the page.

```dart
StyledPopover(
  popoverStyle: const Style(width: 280),
  builder: (context, close) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      filters,
      StyledButton(onPressed: close, child: const Text('Done')),
    ],
  ),
  child: const Text('Filter'),
)
```

A tap beside it or the escape key also closes it.

The surface opens beside its button. Or the button itself `morphs` into the
surface, as a `StyledPopover.floating` does.

**`StyledPopover(…)`**

- `required Widget Function(BuildContext context, VoidCallback close) builder`: Builds what is in the surface. With `close`, you can close it.
- `RawPopoverPlacement placement = const RawPopoverPlacement(gap: 6)`: Where the surface opens, if there is enough space.
- `bool? morphs`: Whether the button itself turns into the surface, instead of having it beside it. If you leave it out, `StyledThemeData.popupsMorph` says that. The surface then starts with the shape, the color and the size of the button, and covers it. The `placement` says to which side it grows: one that is below the button keeps its top edge. A button of your own fades into the surface.
- `bool enabled = true`: Whether the surface can open.
- `Style? style`: What the button looks like, on top of `StyledThemeData.button`, `StyledThemeData.secondaryButton`, `StyledThemeData.plainButton`, `StyledThemeData.iconButton` or `StyledThemeData.floatingButton`. While the surface is open beside it, it is in the state `WidgetState.selected`.
- `Style? popoverStyle`: What the surface looks like, on top of `StyledThemeData.popover`. Its `Style.hidden` says how it opens.
- `bool isScrollable = true`: Whether the content scrolls if there is too little space. If not, it has to do that itself, for example with a `ListView`.
- `String? semanticLabel`: What a screen reader calls the button and the surface. A button with only an icon needs this.
- `FocusNode? focusNode`: Lets you give the button the focus.
- `required Widget child`: What is in the button.

**`StyledPopover.secondary(…)`**: Creates a surface with a button that looks like a
`StyledButton.secondary`.

- `builder`, `placement`, `morphs`, `enabled`, `style`, `popoverStyle`, `isScrollable`, `semanticLabel`, `focusNode`, `child`: as in `StyledPopover`

**`StyledPopover.plain(…)`**: Creates a surface with a button that looks like a `StyledButton.plain`.

- `builder`, `placement`, `morphs`, `enabled`, `style`, `popoverStyle`, `isScrollable`, `semanticLabel`, `focusNode`, `child`: as in `StyledPopover`

**`StyledPopover.icon(…)`**: Creates a surface with a button that looks like a `StyledIconButton`. The
`semanticLabel` is also its tooltip.

- `required String semanticLabel`: What a screen reader calls the button and the surface. A button with only an icon needs this.
- `required Widget icon`: The icon of a `StyledPopover.floating`.
- `builder`, `placement`, `morphs`, `enabled`, `style`, `popoverStyle`, `isScrollable`, `focusNode`: as in `StyledPopover`

**`StyledPopover.floating(…)`**: Creates a surface with a button that looks like a `StyledButton.floating`,
such as a small form for something new.

The button turns into the surface. It is for the lower right corner of a
page, so the surface grows upwards and to the left. At another place, it
needs another `placement`.

- `RawPopoverPlacement placement = const RawPopoverPlacement(side: RawPopoverSide.above, align: RawPopoverAlign.end, gap: 6)`: Where the surface opens, if there is enough space.
- `bool? morphs = true`: Whether the button itself turns into the surface, instead of having it beside it. If you leave it out, `StyledThemeData.popupsMorph` says that. The surface then starts with the shape, the color and the size of the button, and covers it. The `placement` says to which side it grows: one that is below the button keeps its top edge. A button of your own fades into the surface.
- `required Widget icon`: The icon of a `StyledPopover.floating`.
- `Widget? child`: What is in the button.
- `builder`, `enabled`, `style`, `popoverStyle`, `isScrollable`, `semanticLabel`, `focusNode`: as in `StyledPopover`

**`StyledPopover.custom(…)`**: Creates a surface that anything can open.

- `required StyledPopupButtonBuilder buttonBuilder`: Builds something that opens the surface.
- `builder`, `placement`, `morphs`, `enabled`, `popoverStyle`, `isScrollable`, `semanticLabel`: as in `StyledPopover`

See also [`StyledButton`](button.md), [`StyledPopupButtonBuilder`](menu-button.md), [`RawPopoverAlign`](../raw.md#rawpopoveralign), [`RawPopoverPlacement`](../raw.md#rawpopoverplacement), [`RawPopoverSide`](../raw.md#rawpopoverside).
