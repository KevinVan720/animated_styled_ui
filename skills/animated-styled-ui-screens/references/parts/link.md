# Link

## `StyledLink`

Some words that open something else, such as another page.

```dart
StyledLink(onPressed: openTerms, child: const Text('Terms'))
```

It can also be in the middle of a text. There it has the font of the words
around it, and it stays together if the text has several lines:

```dart
Text.rich(
  TextSpan(
    text: 'Please read our ',
    children: [
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: StyledLink(onPressed: openTerms, child: const Text('terms')),
      ),
      const TextSpan(text: ' first.'),
    ],
  ),
)
```

For something that happens on the same page, there is a `StyledButton`.

**`StyledLink(…)`**

- `required VoidCallback? onPressed`: Opens what the link is about. Without it, the link is disabled, and there is no line below it.
- `Style? style`: What it looks like, on top of `StyledThemeData.link`. The line below it has the color of its words. A `TextStyle.decoration` can change or remove it.
- `String? semanticLabel`: What a screen reader says instead of the texts in the link.
- `FocusNode? focusNode`: Lets you give the link the focus.
- `bool autofocus = false`: Whether the link has the focus at the start.
- `required Widget child`: Its words, usually a `Text`. They should say what it opens.

See also [`StyledButton`](button.md).
