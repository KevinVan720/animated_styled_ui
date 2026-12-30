# Carousel

## `StyledCarousel`

Some pages beside each other, such as pictures, which somebody swipes
through.

```dart
StyledCarousel(
  semanticLabel: 'Pictures',
  itemCount: pictures.length,
  itemBuilder: (context, index) => Image(image: pictures[index]),
)
```

Below the pages, there is a dot for each of them. Where there is a mouse,
there are also buttons for the page before and after this one.

Without a height, each page is as wide as there is space, and has a ratio of
16 to 9. For anything else, put the carousel into a `SizedBox` or an
`AspectRatio`. The dots are in there, too.

With a `controller`, you can go to a page, and know which one it is. With a
`PageStorageKey`, it remembers its page, for example in a list that somebody
scrolls away and back.

**`StyledCarousel(…)`**

- `RawCarouselController? controller`: Goes to other pages, knows the current one, and tells its listeners about a new one. It can only go to a page that is there already. So if you have just added one, first wait for the end of the frame:

  ```dart
  setState(() => photos.add(photo));
  await WidgetsBinding.instance.endOfFrame;
  controller.animateToPage(photos.length - 1);
  ```

- `bool loop = false`: Whether the first page comes again after the last one.
- `Style? buttonStyle`: What the buttons for the page before and after this one look like, on top of `StyledThemeData.iconButton`.
- `Style? dotStyle`: What each dot looks like, on top of `StyledThemeData.pageDot`. That of the current page is in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader calls all of it.
- `FocusNode? focusNode`: Lets you give the dots the focus. Then the arrow keys go to other pages.
- `bool autofocus = false`: Whether the dots have the focus at the start.
- `required int itemCount`: How many pages there are. If the current one is gone, the last one is there instead.
- `required IndexedWidgetBuilder itemBuilder`: Builds a page. The first one has the index 0.

See also [`RawCarouselController`](../raw.md#rawcarouselcontroller).
