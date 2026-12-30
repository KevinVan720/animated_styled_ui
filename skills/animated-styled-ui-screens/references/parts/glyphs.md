# Glyphs

## `StyledGlyph`

One of the icons that the components draw by themselves, such as an arrow or
a cross.

```dart
StyledIconButton(
  onPressed: search,
  semanticLabel: 'Search',
  icon: const StyledGlyph(RawGlyph.search),
)
```

It has the size and the color of an `Icon` in the same place. A theme can
have other ones, for example from an icon font:

```dart
const StyledThemeData(
  glyphs: RawGlyphs.icons({RawGlyph.search: Icons.search}),
)
```

**`StyledGlyph(…)`**

- `RawGlyph role`: What it stands for.
- `double? size`: How large it is, if not like the icons around it.
- `Color? color`: Its color, if not that of the texts around it.
- `String? semanticLabel`: What a screen reader says for it. Without this, it says nothing.

- `StyledGlyph.picture`: The role of an icon for a picture that isn't there, such as in a `StyledMedia`.
- `StyledGlyph.file`: The role of an icon for a file, such as in a `StyledFileUpload`.
- `StyledGlyph.copy`: The role of an icon for a copy, such as in a `StyledCodeBlock`.

See also [`StyledIconButton`](icon-button.md), [`RawGlyph`](../raw.md#rawglyph), [`RawGlyphs`](../raw.md#rawglyphs).
