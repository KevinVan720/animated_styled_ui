# Code block

## `StyledCodeBlock`

Some lines of code, a command, or anything else that somebody may want to
copy.

```dart
const StyledCodeBlock('flutter pub add animated_styled_ui')
```

Its button copies all of it, and shows a check mark after that. Lines that
are too long can be scrolled to the side, unless they `wrap`.

With `StyledCodeBlock.lines`, each line can have colors of its own, and show
that a change adds it or takes it away:

```dart
StyledCodeBlock.lines(
  const [
    RawCodeLine('final speed = 3;', change: RawLineChange.removed),
    RawCodeLine('final speed = 5;', change: RawLineChange.added),
  ],
  label: 'train.dart',
  lineNumbers: true,
)
```

All letters are equally wide, in a font that every computer and every phone
has. A browser doesn't, so there, your app has to bring one along:

```dart
const StyledThemeData(
  codeBlock: Style(textStyle: TextStyle(fontFamily: 'JetBrains Mono')),
)
```

**`StyledCodeBlock(…)`**

- `String code`: The code.
- `String? label`: What is above the code, such as the name of a file or a language.
- `bool lineNumbers = false`: Whether each line has its number in front of it. Nobody copies that.
- `bool wrap = false`: Whether a long line goes on in the next one. Otherwise, somebody can scroll it to the side.
- `TextDirection? textDirection`: In which direction the lines are read. Without this, it is from left to right, like code in any language.
- `bool copyable = true`: Whether there is a button that copies all of it.
- `VoidCallback? onCopy`: Called after somebody has copied it.
- `Style? style`: What the box looks like, on top of `StyledThemeData.codeBlock`. Its `Style.textStyle` is that of the code.
- `Style? labelStyle`: What the `label` looks like, on top of `StyledThemeData.codeLabel`.
- `Style? lineStyle`: What each line looks like, on top of `StyledThemeData.codeLine`. This is a box behind it, from one side to the other. A new line has the style for `WidgetState.selected`, and one that is taken away the one for `WidgetState.error`.
- `Style? buttonStyle`: What the button that copies the code looks like, on top of `StyledThemeData.innerButton`.

**`StyledCodeBlock.lines(…)`**: Creates a box with some lines that can have colors, and that can be new or
taken away.

The colors are in the `span` of a line. A copy has no lines that are taken
away.

- `List<RawCodeLine> lines`: The same as lines.
- `label`, `lineNumbers`, `wrap`, `textDirection`, `copyable`, `onCopy`, `style`, `labelStyle`, `lineStyle`, `buttonStyle`: as in `StyledCodeBlock`

See also [`RawCodeLine`](../raw.md#rawcodeline), [`RawLineChange`](../raw.md#rawlinechange).
