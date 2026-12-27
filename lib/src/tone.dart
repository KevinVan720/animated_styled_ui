/// What something is about, such as a tag, a banner or a message.
///
/// Each one has a color that comes from the theme.
enum StyledTone {
  /// Nothing special. It has the color of the texts around it.
  neutral,

  /// Something that should be seen first, in the color of the buttons.
  accent,

  /// Something that is good to know.
  info,

  /// Something that went well.
  success,

  /// Something that could go wrong.
  warning,

  /// Something that is wrong, or can't be undone.
  error,
}
