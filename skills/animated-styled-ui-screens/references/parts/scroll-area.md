# Scroll area

## `StyledScrollArea`

A part of a page that scrolls by itself, with a scrollbar.

```dart
SizedBox(
  height: 240,
  child: StyledScrollArea(
    semanticLabel: 'Stops',
    child: Column(children: [for (final stop in stops) Text(stop)]),
  ),
)
```

It is as large as the `child`, if there is enough space for that. If there
is less, somebody can scroll it with a finger, a wheel, the scrollbar, or
the keyboard.

A list with hundreds of rows should only build those that somebody can see:

```dart
StyledScrollArea.builder(
  builder: (context, controller) => ListView.builder(
    controller: controller,
    itemBuilder: (context, index) => Text('$index'),
  ),
)
```

**`StyledScrollArea(…)`**

- `ScrollController? controller`: Lets you scroll it, and knows how far it is scrolled.
- `Axis axis = Axis.vertical`: Whether it goes down or to the side.
- `bool thumbVisibility = false`: Whether the scrollbar is always there, beside the content. Otherwise, it only appears in front of it while something scrolls, or with a mouse.
- `Style? scrollbarStyle`: What the track of the scrollbar looks like, on top of `StyledThemeData.scrollbar`. Its `Style.width` is how thick it is, also if it lies on its side.
- `Style? thumbStyle`: What moves in it, on top of `StyledThemeData.scrollbarThumb`.
- `String? semanticLabel`: What a screen reader calls this part of the page.
- `FocusNode? focusNode`: Lets you give it the focus, if there is anything to scroll.
- `bool autofocus = false`: Whether it has the focus at the start.
- `required Widget child`: What scrolls.

**`StyledScrollArea.builder(…)`**: Puts a scrollbar beside a scroll view of your own, such as a `ListView`.

- `required Widget Function(BuildContext context, ScrollController controller) builder`: Builds a scroll view with this controller.
- `controller`, `axis`, `thumbVisibility`, `scrollbarStyle`, `thumbStyle`, `semanticLabel`, `focusNode`, `autofocus`: as in `StyledScrollArea`
