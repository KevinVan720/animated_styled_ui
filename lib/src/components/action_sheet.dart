import 'dart:math' show max;

import 'package:animated_styled_ui/src/above.dart';
import 'package:animated_styled_ui/src/components/dialog.dart';
import 'package:animated_styled_ui/src/components/sheet.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/surface_header.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Shows what somebody can do with one thing. On a phone, this is a list at the
/// bottom of the screen, close to the thumb. In a wide window, it is in the
/// middle.
///
/// ```dart
/// final choice = await showStyledActionSheet(
///   context: context,
///   title: 'Lake.jpg',
///   actions: const [
///     StyledAlertAction(label: 'Share', value: Choice.share),
///     StyledAlertAction(
///       label: 'Delete',
///       value: Choice.delete,
///       isDestructiveAction: true,
///     ),
///   ],
/// );
/// ```
///
/// The [title] and the [message] say what this is about. The future completes
/// with the value of the action that somebody has chosen.
///
/// Below the [actions], there is always a button that only closes all of it.
/// Its text is the [cancelLabel], or "Cancel" in the language of the app. The
/// escape key, the back button, a tap beside it and a finger that pulls it down
/// do the same, and the future completes with null. If the last two of them
/// shouldn't do that, it isn't [barrierDismissible].
///
/// If there are more actions than fit on the screen, they scroll.
///
/// The [style] goes on top of [StyledThemeData.actionSheet], the [titleStyle]
/// on top of [StyledThemeData.dialogTitle], and the [itemStyle] on top of
/// [StyledThemeData.actionSheetItem]. The button that closes it has the form of
/// the other ones, but not their colors.
///
/// If it [morphs], it grows out of what somebody has just pressed, see
/// [showStyledDialog].
Future<T?> showStyledActionSheet<T>({
  required BuildContext context,
  String? title,
  String? message,
  required List<StyledAlertAction<T>> actions,
  String? cancelLabel,
  Style? style,
  Style? titleStyle,
  Style? itemStyle,
  String? semanticLabel,
  bool barrierDismissible = true,
  Color barrierColor = const Color(0x66000000),
  bool? morphs,
}) {
  Widget build(BuildContext context) => _Actions(
    title: title,
    message: message,
    actions: actions,
    cancelLabel: cancelLabel,
    titleStyle: titleStyle,
    itemStyle: itemStyle,
  );
  final label = semanticLabel ?? title ?? message;
  if (RawWindowSizeClass.of(context) == RawWindowSizeClass.compact) {
    return openSheet(
      context: context,
      morphs: morphs,
      lookOf: (context) => _lookOf(context, style, isPhone: true),
      semanticLabel: label,
      isScrollable: false,
      hasCloseButton: true,
      enableDrag: barrierDismissible,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      builder: build,
    );
  }
  return openDialog(
    context: context,
    morphs: morphs,
    lookOf: (context) => _lookOf(context, style, isPhone: false),
    semanticLabel: label,
    isScrollable: false,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    builder: build,
  );
}

Style _lookOf(BuildContext context, Style? own, {required bool isPhone}) {
  final base = BaseLook.of(context);
  return lookOf(
    context,
    base: base,
    plain: plainSurface(base).merge(
      Style(
        width: isPhone ? double.infinity : 360,
        maxWidth: 480,
        // Below it, there can be a line that takes somebody back to all apps.
        margin: isPhone
            ? EdgeInsets.fromLTRB(
                8,
                16,
                8,
                max(8, MediaQuery.paddingOf(context).bottom),
              )
            : const EdgeInsets.all(24),
        padding: const EdgeInsets.all(12),
        selfAlignment: isPhone ? Alignment.bottomCenter : Alignment.center,
        shape: base.corners(2, 28),
        motion: base.slowMotion,
        hidden: isPhone ? null : const Style(opacity: 0, scale: 0.94),
      ),
    ),
    part: (theme) => theme.actionSheet,
    own: own,
  );
}

class _Actions<T> extends StatelessWidget {
  const _Actions({
    required this.title,
    required this.message,
    required this.actions,
    required this.cancelLabel,
    required this.titleStyle,
    required this.itemStyle,
  });

  final String? title, message, cancelLabel;
  final List<StyledAlertAction<T>> actions;
  final Style? titleStyle, itemStyle;

  @override
  Widget build(BuildContext context) {
    // Whoever just presses a key shouldn't delete anything.
    final first = actions.indexWhere((action) => !action.isDestructiveAction);
    return Above(
      texts: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (title != null || message != null) _about(),
          for (final (index, action) in actions.indexed)
            _Item(
              label: action.label,
              style: itemStyle,
              action: action,
              autofocus: index == first,
            ),
        ],
      ),
      buttons: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: _Item(
          label:
              cancelLabel ??
              RawWidgetsLocalizations.of(context).cancelButtonLabel,
          style: itemStyle,
          action: null,
          autofocus: first < 0,
        ),
      ),
    );
  }

  Widget _about() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    child: OtherFont(
      textAlign: TextAlign.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          if (title case final title?) SurfaceTitle(title, style: titleStyle),
          if (message case final message?) Text(message),
        ],
      ),
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item({
    required this.label,
    required this.style,
    required this.action,
    required this.autofocus,
  });

  final String label;

  /// The style of all of them.
  final Style? style;

  /// What it does. Without an action, it only closes the sheet.
  final StyledAlertAction<Object?>? action;

  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context), action = this.action;
    final isQuiet = action == null;
    Style look(Set<WidgetState> states, [Style? red]) {
      final own = (style ?? const Style()).merge(red).merge(action?.style);
      return lookOf(
        context,
        base: base,
        plain: _plainItem(base, isQuiet: isQuiet),
        formOf: (theme) => isQuiet ? theme.actionSheetItem : null,
        part: (theme) => isQuiet ? null : theme.actionSheetItem,
        own: isQuiet ? withoutColors(own) : own,
        states: states,
        answersTo: answersToPress,
      );
    }

    return RawTapTargetPadding(
      child: CanOpen(
        builder: (context, opener) => RawButton(
          onPressed: opener.around(() => Navigator.pop(context, action?.value)),
          autofocus: autofocus,
          builder: (context, states, _) => Part(
            look: action?.isDestructiveAction ?? false
                ? look(states, base.destructiveTextOn(look(states)))
                : look(states),
            states: states,
            opener: opener,
            child: Center(heightFactor: 1, child: Text(label)),
          ),
        ),
      ),
    );
  }
}

Style _plainItem(BaseLook base, {required bool isQuiet}) => Style(
  minHeight: 48,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  color: base.tint(isQuiet ? 0 : 0.07),
  shape: base.corners(),
  textStyle: TextStyle(color: base.ink, fontWeight: FontWeight.w600),
  textAlign: TextAlign.center,
  motion: base.motion,
  focused: base.focusRing,
  pressed: const Style(scale: 0.98),
);
