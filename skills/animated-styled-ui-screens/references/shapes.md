# Shapes

These are for `Style.shape`, beside those of Flutter: `RoundedRectangleBorder`, `StadiumBorder`, `CircleBorder`, `BeveledRectangleBorder`, `ContinuousRectangleBorder` and so on. Every one of them can turn into every other one. All sizes are in pixels. What ends in `Fraction` is from 0 to 1.

## `RectangleShapeBorder`

A box with corners that can be round, straight, or cut out.

**`RectangleShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `BorderRadiusGeometry borderRadius = BorderRadius.zero`: How large each corner is. If they don't fit into the box, all of them are scaled down by the same amount. So a very large radius makes the ends of the box round.
- `RectangleCornerStyles cornerStyles = const RectangleCornerStyles.all(CornerStyle.rounded)`: What each corner looks like, if it has a radius. These don't follow the text direction, also if the `borderRadius` does.

## `RoundedRectangleShapeBorder`

A box with round corners that can have a different border on each side, like
one in CSS.

**`RoundedRectangleShapeBorder(…)`**

- `side`: as in Flutter's `OutlinedBorder`
- `BorderRadiusGeometry borderRadius = BorderRadius.zero`: How large each corner is. If they don't fit into the box, all of them are scaled down by the same amount. So a very large radius makes the ends of the box round.
- `RectangleBorderSides? borderSides`: The borders of all four sides, instead of a single `side`.

## `StarShapeBorder`

A star. The first corner is at the top.

If the box is not a square, the star is stretched.

**`StarShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `int corners = 4`: The number of corners that point to the outside.
- `double insetFraction = 0.5`: How far the star is cut in between its `corners`, from 0 for not at all to 1 for all the way to the middle.
- `double cornerRadius = 0`: The radius of the corners that point to the outside, in pixels.
- `double insetRadius = 0`: The radius of the corners in between, in pixels.
- `CornerStyle cornerStyle = CornerStyle.rounded`: What the corners that point to the outside look like, if they have a `cornerRadius`.
- `CornerStyle insetStyle = CornerStyle.rounded`: What the corners in between look like, if they have an `insetRadius`.

## `PolygonShapeBorder`

A polygon with equal sides. The first corner is at the top.

If the box is not a square, the polygon is stretched.

**`PolygonShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `int sides = 5`: The number of sides, and of corners.
- `double cornerRadius = 0`: The radius of the corners, in pixels.
- `CornerStyle cornerStyle = CornerStyle.rounded`: What the corners look like, if they have a `cornerRadius`.

## `BubbleShapeBorder`

A speech bubble: a box with round corners, and an arrow at one edge.

The arrow is inside of the box of the shape. So what is in the bubble needs a
padding of at least `arrowHeight` at that `edge`.

```dart
// The arrow of a chat bubble, 24 pixels from the left.
const BubbleShapeBorder(arrowCenterFraction: 0, arrowOffset: 24)
```

**`BubbleShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `ShapeSide edge = ShapeSide.bottom`: The edge with the arrow.
- `double cornerRadius = 6`: The radius of all four corners, in pixels. It gets smaller if there is no room between a corner and the arrow.
- `double arrowHeight = 12`: How long the arrow is, in pixels. The rest of the box is for the bubble.
- `double arrowWidth = 20`: How wide the arrow is at the bubble, in pixels.
- `double arrowCenterFraction = 0.5`: Where the arrow is, from 0 at the left to 1 at the right. If it is at the left or the right edge, 0 is the top and 1 the bottom. The arrow gets narrower at both ends. To keep it away from them, use an `arrowOffset`.
- `double? arrowHeadFraction`: Where the arrow points at, from 0 to 1 like `arrowCenterFraction`. Without it, the arrow is straight.
- `double arrowOffset = 0`: How far the arrow is moved to the right or the bottom, in pixels. With an `arrowCenterFraction` of 0 or 1, this is how far it is from that end, no matter how large the bubble is. From the right end, it is negative.

## `ArcShapeBorder`

A box with an arc instead of one of its edges.

**`ArcShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `ShapeSide edge = ShapeSide.bottom`: The edge that is an arc.
- `double arcHeight = 20`: How far the arc goes into the box, in pixels. At most it is half a circle, or goes to the middle of the box.
- `bool isOutward = true`: Whether the arc is curved to the outside. In both cases it is inside of the box.

## `ArrowShapeBorder`

An arrow that points at one edge of its box.

**`ArrowShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `ShapeSide edge = ShapeSide.right`: The edge that the arrow points at.
- `double arrowHeightFraction = 0.25`: How long the head of the arrow is, from 0 to 1. At 1, there is no tail.
- `double tailWidthFraction = 0.4`: How wide the tail of the arrow is, from 0 to 1. At 1, it is as wide as the head.

## `TrapezoidShapeBorder`

A box with one edge that is shorter than the others.

**`TrapezoidShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `ShapeSide edge = ShapeSide.bottom`: The edge that is shorter.
- `double insetFraction = 0.2`: How much is missing at both ends of the `edge`, from 0 to 1. At 0.5 there is nothing left of it, and the shape is a triangle.

## `TriangleShapeBorder`

A triangle between any three points of its box.

**`TriangleShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `AlignmentGeometry point1 = Alignment.topLeft`: One of the corners, in any order. If it is outside of the box, it is moved to its edge.
- `AlignmentGeometry point2 = Alignment.topRight`: One of the corners, in any order. If it is outside of the box, it is moved to its edge.
- `AlignmentGeometry point3 = Alignment.bottomCenter`: One of the corners, in any order. If it is outside of the box, it is moved to its edge.

## `CircleShapeBorder`

A circle, or an ellipse if the box is not a square.

**`CircleShapeBorder(…)`**

- `BorderSide side = BorderSide.none`

## `PathShapeBorder`

Any shape that lines and curves can describe.

**`PathShapeBorder(…)`**

- `BorderSide side = BorderSide.none`
- `required DynamicPath path`

- `DynamicPath get path`: A copy of the outline. Changing it doesn't change this shape, use `copyWith` for that.

## `CornerStyle`

What a corner looks like.

- `CornerStyle.rounded`: A part of a circle or an ellipse that is curved to the outside.
- `CornerStyle.concave`: A part of a circle or an ellipse that is curved to the inside.
- `CornerStyle.straight`: A straight cut.
- `CornerStyle.cutout`: A step to the inside.

## `RectangleCornerStyles`

The styles of the four corners of a box.

**`RectangleCornerStyles.only(…)`**: Corners with different styles. Those that are left out are rounded.

- `CornerStyle topLeft = CornerStyle.rounded`: The style of this corner.
- `CornerStyle bottomLeft = CornerStyle.rounded`: The style of this corner.
- `CornerStyle topRight = CornerStyle.rounded`: The style of this corner.
- `CornerStyle bottomRight = CornerStyle.rounded`: The style of this corner.

**`RectangleCornerStyles.all(…)`**: Four corners with the same `style`.

- `CornerStyle style`

- `Map<String, dynamic> toJson()`: The styles as a map that can be encoded as JSON.

## `ShapeSide`

An edge of the box of a shape.

- `ShapeSide.bottom`: The edge at the bottom.
- `ShapeSide.top`: The edge at the top.
- `ShapeSide.left`: The edge on the left, also if the text runs from right to left.
- `ShapeSide.right`: The edge on the right, also if the text runs from right to left.

## `DynamicBorderSide`

A `BorderSide` that can have a gradient, and go only a part of the way around.

All shapes of this package take it as their `side`. It also fits wherever
Flutter takes a `BorderSide`, but the shapes of Flutter only draw its color.

```dart
// Half of a ring, with round ends.
const CircleShapeBorder(
  side: DynamicBorderSide(
    width: 8,
    gradient: SweepGradient(colors: [Colors.blue, Colors.purple]),
    endFraction: 0.5,
    strokeCap: StrokeCap.round,
  ),
)
```

**`DynamicBorderSide(…)`**

- `color`: as in Flutter's `BorderSide`
- `width`: as in Flutter's `BorderSide`
- `style`: as in Flutter's `BorderSide`
- `strokeAlign`: as in Flutter's `BorderSide`
- `Gradient? gradient`: Replaces the `color`. Only the opacity of the color is still used.
- `double beginFraction = 0`: Where the border begins on its way around the shape, from 0 to 1. It doesn't matter whether this or the `endFraction` is larger.
- `double endFraction = 1`: Where the border ends on its way around the shape, from 0 to 1.
- `double shiftFraction = 0`: How far the border is moved along the shape, from 0 to 1. This only makes a difference if not all of it is drawn. Animate it to let a piece of a border run around the shape.
- `StrokeJoin strokeJoin = StrokeJoin.miter`: What the corners of the border look like. This can only be seen at corners of the shape that the border goes around on the outside.
- `StrokeCap strokeCap = StrokeCap.butt`: What both ends of the border look like, if not all of it is drawn.

**`DynamicBorderSide.fromBorderSide(…)`**: A `DynamicBorderSide` that looks like `side`.

- `BorderSide side`

- `Map<String, dynamic> toJson()`: The side as a map that can be encoded as JSON.
- `DynamicBorderSide.none`: A side that isn't drawn.
- `bool get isWhole`: Whether the border goes all the way around the shape.

## `ShapeShadow`

A `BoxShadow` that can have a gradient.

Only the widgets of this package draw the gradient. Everywhere else, for
example in a `ShapeDecoration`, the shadow has its `color`.

**`ShapeShadow(…)`**

- `color`: as in Flutter's `BoxShadow`
- `offset`: as in Flutter's `BoxShadow`
- `blurRadius`: as in Flutter's `BoxShadow`
- `spreadRadius`: as in Flutter's `BoxShadow`
- `blurStyle`: as in Flutter's `BoxShadow`
- `Gradient? gradient`: Replaces the `color`. Only the opacity of the color is still used.

**`ShapeShadow.fromBoxShadow(…)`**: A `ShapeShadow` that looks like `source`.

- `BoxShadow source`

- `Map<String, dynamic> toJson()`: The shadow as a map that can be encoded as JSON. To read it, use `parseShapeShadow`.
- `static List<ShapeShadow>? lerpList(List<BoxShadow>? a, List<BoxShadow>? b, double t)`: The shadows on the way from `a` to `b`, one by one. If one list is longer, the rest of it grows or shrinks as in `lerp`.
