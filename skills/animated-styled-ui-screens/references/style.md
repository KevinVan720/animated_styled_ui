# Styles, motion and animations

Everything that can be in a `Style`, and the box that you can put it on. How to use them for a look is in [look.md](look.md).

## `Style`

How a box looks, also while it is hovered, pressed, selected and so on.

```dart
const button = Style(
  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  color: Colors.indigo,
  shape: StadiumBorder(),
  textStyle: TextStyle(color: Colors.white),
  hovered: Style(color: Colors.indigoAccent),
  pressed: Style(scale: 0.95),
);
```

A `StyledContainer` shows it, and moves smoothly from any style to any
other.

All sizes are in pixels. What is left out has no effect.

The styles for the states only need what is different. A box that is in
several of them at once gets all of their styles, one on top of the other:
`hovered`, `focused`, `pressed`, `dragged`, `selected`, `scrolledUnder`,
`error`, `disabled`, `hidden`. So if two of them have the same property, the
later one wins.

A state can have styles for states itself, for when both are true. Put it
into the later one of them:

```dart
selected: Style(color: Colors.green, hovered: Style(color: Colors.lime)),
```

**`Style(…)`**

- `double? width`: How wide the box is. Without one, it is as wide as its content, or as its parent wants it. If it has no content, or a `childAlignment`, it is as wide as it can be, like a `Container`. With `double.infinity`, it is also as wide as it can be, or as its content if there is no limit, such as in a `Row`. With 0, nothing of it can be seen: the content is cut off instead of squeezed. So a box can close and open again.
- `double? height`: How high the box is. See `width`.
- `double? minWidth`: How wide the box is at least, also with a `width` of 0.
- `double? maxWidth`: How wide the box is at most.
- `double? minHeight`: How high the box is at least, also with a `height` of 0.
- `double? maxHeight`: How high the box is at most.
- `EdgeInsetsGeometry? margin`: The empty space around the box.
- `EdgeInsetsGeometry? padding`: The empty space between the edge of the box and its content. A border doesn't add to it. So if the border is wider than the padding, it covers a part of the content.
- `AlignmentGeometry? selfAlignment`: Where the box is in the space that its parent has for it. Without one, it is as large as its parent wants it, like a `Container`.
- `AlignmentGeometry? childAlignment`: Where the content is in the box. This is the `alignment` of a `Container`: with one, the box fills all the space that there is, unless it has a `width` and a `height`.
- `Color? color`: What the box is filled with.
- `Gradient? gradient`: What the box is filled with, instead of the `color`. In a style for a state, a `color` alone replaces the gradient.
- `DecorationImage? image`: A picture on top of the `color` or the `gradient`.
- `Color? overlayColor`: A color on top of all of these, below the content. With a translucent black or white, a hovered or pressed box gets a little darker or lighter, whatever it is filled with.
- `ShapeBorder? shape`: The outline of the box, which can be any shape of Flutter and of the package morphable_shape. Without one, it is a rectangle. It draws its own lines, if it has some and the style has no `side`. In a style for a state, a shape with lines replaces the `side`. Taps outside of it go to what is behind the box, unless there is a part of the content that isn't cut off. See `clipBehavior`.
- `BorderSide? side`: The border of the box, instead of the lines that the `shape` has. With a `DynamicBorderSide`, it can have a gradient, or be drawn only partly. It doesn't take any space, see `padding`.
- `List<BoxShadow>? shadows`: The shadows behind the box. A `ShapeShadow` can have a gradient.
- `List<BoxShadow>? insetShadows`: The shadows on the inside of the box, below the content.
- `BorderSide? outline`: A line around the box, for example to show that it has the focus. It doesn't take any space. It is 2 pixels away from the `shape`. If the `side` is drawn on the outside, the outline is on top of it.
- `Clip? clipBehavior`: Whether the content is cut off at the `shape` of the box. Without one, it isn't. Only while the box is still too small for its content, on the way to another size, it is cut off at the edges of a rectangle.
- `double? opacity`: How opaque the box and its content are, from 0 to 1.
- `double? backdropBlur`: How much of a blur there is on everything behind the box. This is the `sigma` of an `ImageFilter.blur`. It can only be seen if the box itself is translucent.
- `Offset? offset`: How far the box is moved from its place, in pixels. Nothing around it moves. Not even the place where a `GestureDetector` around it gets taps. So put that into the box.
- `Offset? offsetFraction`: How far the box is moved from its place, in addition to the `offset`, as a part of its own size. With an `Offset(0, 1)`, it is as far below its place as it is high. So it can come in from the edge of the screen, no matter how large it is.
- `double? scale`: How much larger the box is drawn. Nothing around it moves.
- `double? turns`: How far the box is rotated clockwise. One turn is all the way around.
- `AlignmentGeometry? transformAlignment`: Which point of the box stays at its place when it has a `scale` or `turns`. Without one, it is the center.
- `TextStyle? textStyle`: What texts in the box look like. What it leaves out is taken from around the box, as usual. Icons get the color, too.
- `TextAlign? textAlign`: How the lines of texts in the box are aligned.
- `MouseCursor? mouseCursor`: What a mouse looks like over the box.
- `StyleMotion? motion`: How the box moves to this style. Without one, it is a `StyleMotion.spring`. A style for a state has the one of the style around it, unless it has its own.
- `StylePainter? painter`: Draws what a style can't describe.
- `Style? hovered`: What is different while a mouse is over the box.
- `Style? focused`: What is different while something in the box has the focus.
- `Style? pressed`: What is different while the box is held down.
- `Style? dragged`: What is different while a finger drags the box. As long as it does, each change of the `offset` and the `offsetFraction` is there at once, and also that of the value for a `painter`. When the finger lets go of the box, that goes on with its speed, if it has to go somewhere else then.
- `Style? selected`: What is different while the box is selected.
- `Style? scrolledUnder`: What is different while something scrolls under the box, such as a page under an app bar.
- `Style? error`: What is different while something is wrong.
- `Style? disabled`: What is different while the box can't be used.
- `Style? hidden`: What is different while the box is hidden. This is also what it looks like before it appears for the first time. So a box with a `hidden: Style(opacity: 0)` fades in, unless it has a `startsHidden: false`.

- `Style merge(Style? over)`: This style with everything on top that `over` has. A `textStyle` and the styles for the states are merged, too.
- `Style resolve(Set<WidgetState> states, {bool hidden = false})`: What the box looks like in these `states`. The result has no styles for states any more.
- `Map<String, dynamic> toJson()`: The style as a map that can be encoded as JSON. To read it, use `Style.fromJson`. These can't be saved: a `painter`, a `shape` or a `gradient` of your own, a shape for a text field, an `image` that is neither a `NetworkImage` nor an `AssetImage`, the `foreground`, the `background` and the `locale` of a `textStyle`, and a curve that is neither one of `Curves` nor a `Cubic`. They are left out, and in debug mode, a message says so. Colors are saved as sRGB, and the headers of a `NetworkImage` never are, because they can contain a password.

## `StyledContainer`

A box with a `style`, which moves smoothly each time that it gets another
one.

```dart
StyledContainer(
  style: Style(
    width: isOpen ? 300 : 120,
    color: isOpen ? Colors.indigo : Colors.teal,
    hovered: const Style(scale: 1.05),
  ),
  child: const Text('Hello'),
)
```

It can go from any style to any other one, also if the last motion isn't
over yet. That includes sizes that depend on the content. For how it moves,
see `Style.motion`.

The box knows itself whether a mouse is over it, whether it is held down,
and whether something in it has the focus. All other states come from
`states`. It only looks different: to do something on a tap, use a
`GestureDetector`, or let it be the background of one of Flutter's buttons,
see `StyledContainer.controlled`.

**`StyledContainer(…)`**

- `Style style = const Style()`: What the box looks like.
- `Set<WidgetState> states = const {}`: The states that the box is in, for example `WidgetState.selected`. While it is `WidgetState.disabled`, it doesn't look hovered, pressed or focused. Taps on it still work.
- `bool hidden = false`: Whether the box moves to its `Style.hidden` and stays there. It can't be tapped or focused then, and a screen reader doesn't find it. If it should also take no space, give the hidden style a height or a width of 0, and no margin. This style also wins against `animations` that have no end, so a box that pulses can still go away. All others first play to their end.
- `bool startsHidden = true`: Whether the box comes from its `Style.hidden` when it is shown for the first time. Otherwise it is just there. This only makes a difference if the `style` has one for `hidden`. Turn it off for the rows that a long list has from the start, if they are hidden with a height of 0. Without a height, all of them have room on the screen, so the list would build every one of them at once. The same goes for `animations` with a height of 0 in their first frame.
- `double value = 0`: A number for a `Style.painter` or for a `StyleTimeline.value`, which moves along with the style. For example, how much of a file is loaded, from 0 to 1. If this isn't a number yet, like 0 / 0, it counts as 0.
- `List<Keyframes> animations = const []`: What the box does on top of its style, for example to shake, to spin, or to follow a scroll position. It can do several of these at once. Each of them has its own trigger and its own timeline, see `Keyframes`.
- `VoidCallback? onEnd`: Called each time that the box has come to rest, also after it has appeared. This is about everything that comes to an end: the way to another style, and `animations` that take a certain time. Those that never end, or follow something else, don't count. If somebody has asked their device for less motion, this can be right after something has changed. See `Keyframes.isEssential`.
- `Widget? child`: What is in the box.

**`StyledContainer.controlled(…)`**: Creates a box that is in the given `states`, and in no others.

This is for a part of a component that knows its states already, such as
the background of one of Flutter's buttons:

```dart
TextButton(
  onPressed: save,
  clipBehavior: Clip.none, // Otherwise it would cut off the shadows.
  style: ButtonStyle(
    padding: const WidgetStatePropertyAll(EdgeInsets.zero),
    minimumSize: const WidgetStatePropertyAll(Size.zero),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    splashFactory: NoSplash.splashFactory,
    backgroundBuilder: (context, states, child) =>
        StyledContainer.controlled(
            states: states, style: style, child: child),
  ),
  child: const Text('Save'),
)
```

- `required Set<WidgetState> states`: The states that the box is in, for example `WidgetState.selected`. While it is `WidgetState.disabled`, it doesn't look hovered, pressed or focused. Taps on it still work.
- `style`, `hidden`, `startsHidden`, `value`, `animations`, `onEnd`, `child`: as in `StyledContainer`

## `StyleMotion`

How a box moves from one style to the next one.

It is a part of a `Style`, and the style that a box moves to decides. So a
box can react to a press at once, and still take its time to come back.

If somebody has asked their device for less motion, a box doesn't bounce. If
they have turned animations off, it changes at once.

**`StyleMotion.spring(…)`**: Moves like a spring. This is what a box does if nothing else is given.

If the style changes again on the way, a box doesn't stop. The next spring
takes over the speed that it has, and turns it into the new direction.
Only if that would take the box further than it was about to go, it gets
slower.

The `duration` is about how long it takes, 300 ms by default. After that,
a box still gets closer to the end, but hardly anybody can see it. The
`bounce` is from 0, which is the default, to almost 1. With one, sizes and
positions go a little too far before they come back, and this takes
longer. Colors never go too far.

- `Duration duration`
- `double bounce`

**`StyleMotion.curve(…)`**: Moves in exactly this time, along a curve. That is `Curves.ease` by
default.

If the box turns back on the way, it takes less time: as much of it as the
box has come of the way.

- `Duration duration`
- `Curve curve`

- `StyleMotion.none`: Changes at once.

## `Keyframes`

Styles that a box goes through one after another, for everything that isn't
a change from one state to another one: to shake a wrong password, to let
something spin while it loads, or to follow a scroll position.

```dart
// Shakes each time that somebody has made another mistake.
Keyframes(
  const [
    Style(),
    Style(offset: Offset(-8, 0)),
    Style(offset: Offset(8, 0)),
    Style(),
  ],
  trigger: StyleTrigger.change(mistakes),
)
```

The `frames` say what happens, the `trigger` says when it starts, and the
`timeline` says what it follows: the time, or something else.

Each frame is laid over the style that the box has anyway. What it leaves
out stays as it is, so an empty one is the box itself. A box can play any
number of keyframes at the same time, each of them with its own trigger and
timeline. If two of them change the same property, the later one in the list
wins.

After the last frame, the box moves back to its own style, if it isn't there
yet. See `Style.motion`.

**`Keyframes(…)`**

- `List<Style> frames`: The styles. Their styles for states are not used.
- `List<double>? stops`: When each frame is reached, from 0 to 1. Without them, the way between all frames is equally long.
- `Curve? curve`: How it moves from each frame to the next one. Without it, that is `Curves.ease` for something that takes some time, and `Curves.linear` for a `timeline` that follows something else.
- `List<Curve>? curves`: A curve for each step, if they aren't all the same. There is one less than there are `frames`.
- `StyleTrigger trigger = const StyleTrigger.visible()`: What starts it. If nothing else is given, it starts as soon as somebody can see the box, and only once.
- `StyleTimeline timeline = const StyleTimeline.time(Duration(milliseconds: 400))`: What it follows, and how fast. If nothing else is given, it takes 400 ms.
- `bool isEssential = false`: Whether it also plays if somebody has asked their device for less motion. This is for what only the motion says, such as that something is loading. Most keyframes are only nice to look at. Without it, whoever wants less motion only sees those that follow something of your app: an animation, a listenable, a value or a state. All others are over at once. So this is also for keyframes that take exactly as long as something else should last, like the bar over a page that turns to the next one at its end.

- `Map<String, dynamic> toJson()`: The keyframes as a map that can be encoded as JSON. To read it, use `Keyframes.fromJson`. Everything that a `Style.toJson` can't save is left out, and so is what belongs to a running app: the value of a `StyleTrigger.change`, a `Listenable`, an animation and a scroll controller. Until somebody gives it back with `copyWith`, such a trigger never starts anything, and such an animation stays at its first frame.

## `StyleTrigger`

What starts `Keyframes`.

If they come to an end, they play once each time, and always to the end. If
they don't, because they repeat or follow something, they go on for as long
as it is true what their trigger is about. So this pulses while a mouse is
over the box:

```dart
const Keyframes(
  [Style(), Style(scale: 1.1)],
  trigger: StyleTrigger.enter(WidgetState.hovered),
  timeline: StyleTimeline.repeat(Duration(milliseconds: 500), reverse: true),
)
```

**`StyleTrigger.visible(…)`**: As soon as somebody can see the box. This is what keyframes do if they
have no other trigger.

So in a list, they wait at their first frame until the box is scrolled
into view. It is about the place that the box has there, and not about
where its `Style.offset` moves it.

The `fraction` says how much of the box there has to be to see, from 0 to
1. If the box is larger than the screen, or than the list, this is about
how much of that it fills.

Unless this is only `once`, they start again each time that the box comes
back. Other frames are no reason to start again. For that, there is
`change`.

Keyframes that follow something else than the time have nothing to wait
for: they are already where they should be when somebody sees the box.
With a `fraction`, or if this isn't only `once`, they wait at their first
frame, too, and move there after that.

- `double fraction`
- `bool once`

**`StyleTrigger.enter(…)`**: Each time that the box gets into this `state`, for example when a mouse
comes to it, or when it is selected.

A box that is already selected when it appears doesn't start anything that
comes to an end.

- `WidgetState state`

**`StyleTrigger.leave(…)`**: Each time that the box isn't in this `state` any more.

- `WidgetState state`

**`StyleTrigger.tap()`**: Each time that the box is tapped or clicked.

A keyboard and a screen reader don't tap on anything. If something also
happens with them, better let the keyframes start when that `change`s
something.

**`StyleTrigger.change(…)`**: Each time that this `value` is another one, for example the number of
messages, or how often somebody has made a mistake.

The first value doesn't start anything. Here, null is one like any other.

- `Object? value`

**`StyleTrigger.listenable(…)`**: Each time that this `listenable` tells its listeners something.

- `Listenable listenable`

## `StyleTimeline`

What `Keyframes` follow. It says how far they are, from 0 at the first frame
to 1 at the last one.

This can be the time, or anything else that changes: how far a page is
scrolled, an animation of your own, or any other `Listenable`.

```dart
// Gets green while a song plays.
Keyframes(
  const [Style(), Style(color: Colors.green)],
  timeline:
      StyleTimeline.listenable(song, () => song.position / song.length),
)
```

**`StyleTimeline.time(…)`**: Goes from the first frame to the last one in this time.

Before that, it waits at the first frame for the length of the `delay`.

- `Duration duration`
- `Duration delay`

**`StyleTimeline.repeat(…)`**: Does the same again and again, for as long as the trigger is true, or only
`count` times.

With `reverse`, it goes back to the first frame each second time, instead
of starting there. The `duration` is the time from one end to the other,
and the `delay` only happens once.

It doesn't cost anything while nobody can see the box.

- `bool reverse`
- `int? count`
- `duration`, `delay`: as in `StyleTimeline.time`

**`StyleTimeline.view(…)`**: Follows the way of the box through the scroll view that it is in: from 0,
where it comes in, to 1, where it has left on the other side. At 0.5, it
is in the middle.

If there is more than one scroll view around the box, this is about the
closest one, or the closest one that scrolls along this `axis`. A list
that is only a part of a page, and has nothing to scroll itself, doesn't
count. Without any scroll view, the box keeps its own style.

- `Axis? axis`

**`StyleTimeline.scroll(…)`**: Follows how far something is scrolled: from 0 at the start to 1 at the
end, or after this `distance` in pixels.

This is the scroll view with this `controller`, or else the one that the
box is in, like for a `view`.

- `ScrollController? controller`
- `double? distance`

**`StyleTimeline.animation(…)`**: Follows an `animation` of your own, such as an `AnimationController`, the
animation of a route, or a `ValueNotifier`.

If it bounces, so do sizes and positions: beyond 0 and 1, they go on in
the same direction for a moment.

- `ValueListenable<double> animation`

**`StyleTimeline.listenable(…)`**: Follows anything else that tells its listeners when it changes. Then
`progress` has to say how far it is.

- `Listenable listenable`
- `double Function() progress`

**`StyleTimeline.value()`**: Follows the `value` of the `StyledContainer`.

That is a number from the state of your app. If it changes, it moves to
the new one like everything else in the style, so nothing jumps.

**`StyleTimeline.state(…)`**: Follows how much the box is in this `state`: from 0 to 1 while it gets
there, and back again.

So the keyframes are the way between two states, if it isn't a straight
one. How long it takes is up to the `Style.motion`.

- `WidgetState state`

## `StylePainter`

Draws what a `Style` can't describe, for example a check mark that draws
itself.

It is never told that a box is selected, only how selected it is right now.
So what it draws moves together with everything else:

```dart
class Underline extends StylePainter {
  const Underline();

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    super.paintOver(canvas, box);
    final Size(:width, :height) = box.size;
    final length = width * box.selected;
    canvas.drawRect(Rect.fromLTWH(0, height - 2, length, 2),
        Paint()..color = const Color(0xFF3F51B5));
  }
}
```

If two styles have different painters, one of them fades into the other. So
a painter with properties needs an `==`, or a box thinks that it has changed
each time that a widget is built.

This class itself draws what the style says, and nothing else.

**`StylePainter()`**

- `void paint(Canvas canvas, StyledBox box)`: Draws behind the content. Unless it is overridden, this is the background of the style: its shadows, and what it is filled with.
- `void paintOver(Canvas canvas, StyledBox box)`: Draws in front of the content. Unless it is overridden, these are the lines of the style: its border and its outline. To keep them, call this with `super`, too.
- `StylePainter? lerpTo(StylePainter next, double t)`: The painter on the way from this one to the `next` one, which can be of any class. Return null, like this does, if there is none. Then one fades into the other.

  ```dart
  @override
  StylePainter? lerpTo(StylePainter next, double t) =>
      next is Bar ? Bar(lerpDouble(length, next.length, t)!) : null;
  ```

## `StyledBox`

The box that a `StylePainter` draws, as it is at this moment.

Its top left corner is at `Offset.zero`.

- `void paintBackground(Canvas canvas)`: Draws the shadows of the style, and what it is filled with.
- `void paintLines(Canvas canvas)`: Draws the border and the outline of the style.

## `RestingTextStyle`

The style that the texts in the `child` have once their box has come to
rest.

While a `StyledContainer` moves to another text style, `DefaultTextStyle`
changes in every frame, and everything that uses it is built again. That is
right for a text. But whatever moves to its own look by itself only has to
know where the texts are going, and that changes only once:

```dart
StyledContainer(
  style: Style(
    side: BorderSide(color: RestingTextStyle.of(context).color!),
  ),
)
```

Each `StyledContainer` has one around its content. You only need one of your
own right below a `DefaultTextStyle` that also moves.

**`RestingTextStyle(…)`**

- `required TextStyle style`: What the texts look like in the end.
- `required child`: as in Flutter's `InheritedTheme`

- `static TextStyle of(BuildContext context)`: What the texts at this `context` look like in the end. If there is another `DefaultTextStyle` in between, that is what they look like right now.
