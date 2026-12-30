import 'dart:async';

import 'package:animated_styled_ui/src/above.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/page.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/popup.dart';
import 'package:animated_styled_ui/src/surface.dart';
import 'package:animated_styled_ui/src/surface_header.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Opens a dialog in front of the page.
///
/// ```dart
/// final name = await showStyledDialog<String>(
///   context: context,
///   title: 'Rename',
///   builder: (context) => RenameForm(
///     onDone: (name) => Navigator.pop(context, name),
///   ),
/// );
/// ```
///
/// As in Flutter's `showDialog`, [Navigator.pop] closes it, and the future
/// completes with what you pass to that. A tap beside the dialog, the escape
/// key and the back button also close it, with null.
///
/// The [style] goes on top of [StyledThemeData.dialog]. Its
/// [Style.selfAlignment] says where the dialog is on the screen, its
/// [Style.margin] how close it can get to the edges, and its [Style.hidden] how
/// it opens and closes. The dialog always stays above the keyboard of a phone.
///
/// If there is too little space, the content scrolls below the [title]. With an
/// [isScrollable] of false, it has to do that itself, for example with a
/// [ListView]. Without a title, the [semanticLabel] is what a screen reader
/// calls the dialog.
///
/// The [titleStyle] goes on top of [StyledThemeData.dialogTitle].
///
/// If it [morphs], it grows out of what somebody has just pressed: a button, a
/// card, a row of a list, or an item of a menu. When it closes, it goes back
/// into that. The app doesn't have to say what it was. If there is nothing like
/// that, the dialog opens as always. The default is
/// [StyledThemeData.popupsMorph].
///
/// The dialog has the themes and the texts of the page that opens it. It is in
/// front of the whole app, so also of a bar at the bottom.
Future<T?> showStyledDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  Style? style,
  Style? titleStyle,
  String? semanticLabel,
  bool isScrollable = true,
  bool barrierDismissible = true,
  Color barrierColor = const Color(0x66000000),
  bool? morphs,
}) => openDialog(
  context: context,
  morphs: morphs,
  lookOf: (context) => dialogLookOf(context, style),
  title: title,
  titleStyle: titleStyle,
  semanticLabel: semanticLabel,
  isScrollable: isScrollable,
  barrierDismissible: barrierDismissible,
  barrierColor: barrierColor,
  builder: builder,
);

/// One of the buttons of [showStyledAlert], or of an action sheet.
@immutable
class StyledAlertAction<T> with Diagnosticable {
  /// Creates a button that closes the alert or the sheet with a [value].
  const StyledAlertAction({
    required this.label,
    this.value,
    this.isDestructiveAction = false,
    this.style,
  });

  /// Its text.
  final String label;

  /// What the future completes with that opened the alert or the sheet.
  final T? value;

  /// Whether it deletes something, or does something else that can't be undone.
  /// Then it has the color of an error, and it never has the focus at the
  /// start.
  final bool isDestructiveAction;

  /// What only this button looks like, on top of
  /// [StyledThemeData.actionSheetItem] in an action sheet. In an alert, this is
  /// [StyledThemeData.button] or [StyledThemeData.destructiveButton] for the
  /// last one, and [StyledThemeData.secondaryButton] for all others.
  final Style? style;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(DiagnosticsProperty<T>('value', value, defaultValue: null))
      ..add(
        FlagProperty(
          'isDestructiveAction',
          value: isDestructiveAction,
          ifTrue: 'destructive',
        ),
      );
  }
}

/// Asks something that somebody has to answer, or says something important.
///
/// ```dart
/// final isSure = await showStyledAlert(
///   context: context,
///   title: 'Delete this photo?',
///   message: 'You can not undo this.',
///   actions: const [
///     StyledAlertAction(label: 'Cancel', value: false),
///     StyledAlertAction(
///       label: 'Delete',
///       value: true,
///       isDestructiveAction: true,
///     ),
///   ],
/// );
/// ```
///
/// The last one of the [actions] is the most important one, so it looks like
/// that. If they don't fit beside each other, they are above each other.
///
/// Below the [message], there can be some more [content], such as a text field.
/// The alert is as wide as the widest thing in it, so something that can't be
/// measured, such as a [ListView], needs a [SizedBox] with a width.
///
/// Only an action closes the alert, or the escape key and the back button, with
/// null. If a tap beside it should do that too, set [barrierDismissible].
///
/// An action always closes the alert. For a form that has to be right first,
/// use [showStyledDialog] with some buttons of your own.
///
/// The styles go on top of [StyledThemeData.dialog] and
/// [StyledThemeData.dialogTitle]. If it [morphs], it grows out of what somebody
/// has just pressed, see [showStyledDialog].
Future<T?> showStyledAlert<T>({
  required BuildContext context,
  required String title,
  String? message,
  Widget? content,
  required List<StyledAlertAction<T>> actions,
  Style? style,
  Style? titleStyle,
  bool barrierDismissible = false,
  Color barrierColor = const Color(0x66000000),
  bool? morphs,
}) => openDialog(
  context: context,
  morphs: morphs,
  lookOf: (context) => dialogLookOf(context, style),
  isAlert: true,
  // The texts scroll on their own, so the buttons are always there.
  isScrollable: false,
  barrierDismissible: barrierDismissible,
  barrierColor: barrierColor,
  builder: (context) => _Alert(
    title: title,
    message: message,
    content: content,
    actions: actions,
    titleStyle: titleStyle,
  ),
);

/// Opens something in front of the page that looks as [lookOf] says.
Future<T?> openDialog<T>({
  required BuildContext context,
  required bool? morphs,
  required Style Function(BuildContext context) lookOf,
  String? title,
  Style? titleStyle,
  String? semanticLabel,
  bool isAlert = false,
  required bool isScrollable,
  required bool barrierDismissible,
  required Color barrierColor,
  required WidgetBuilder builder,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final page = PageStyles.of(context, to: navigator.context);
  final Style(:motion, :hidden) = lookOf(pageOf(context));
  final growth = growthIn(context, navigator: navigator, morphs: morphs);
  return navigator.push(
    RawModalDialogRoute<T>(
      isAlert: isAlert,
      semanticLabel: semanticLabel,
      motion: rawMotionOf(motion),
      closeMotion: rawMotionOf(hidden?.motion ?? motion),
      barrierColor: barrierColor,
      barrierDismissible: barrierDismissible,
      builder: (context, details) => LikePage(
        styles: page,
        child: _DialogBox(
          growth: growth,
          open: details.animation,
          lookOf: lookOf,
          title: title,
          titleStyle: titleStyle,
          isScrollable: isScrollable,
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

/// What a dialog looks like that is as wide as [size] says.
Style dialogLookOf(
  BuildContext context,
  Style? own, {
  Style size = const Style(minWidth: 280, maxWidth: 440),
}) {
  final base = BaseLook.of(context);
  return lookOf(
    context,
    base: base,
    plain: plainSurface(base)
        .merge(size)
        .merge(
          Style(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            selfAlignment: Alignment.center,
            shape: base.corners(2, 28),
            motion: base.slowMotion,
            hidden: const Style(opacity: 0, scale: 0.94),
          ),
        ),
    kind: (theme) => theme.popups,
    part: (theme) => theme.dialog,
    own: own,
  );
}

class _DialogBox extends StatefulWidget {
  const _DialogBox({
    required this.growth,
    required this.open,
    required this.lookOf,
    required this.title,
    required this.titleStyle,
    required this.isScrollable,
    required this.child,
  });

  final Growth? growth;
  final Animation<double> open;
  final Style Function(BuildContext context) lookOf;
  final String? title;
  final Style? titleStyle;
  final bool isScrollable;
  final Widget child;

  @override
  State<_DialogBox> createState() => _DialogBoxState();
}

class _DialogBoxState extends State<_DialogBox> {
  @override
  void dispose() {
    widget.growth?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _DialogBox(:title, :titleStyle) = widget;
    final look = widget.lookOf(context);
    // The keyboard and the edges of the screen are outside of the dialog.
    return Padding(
      padding: MediaQuery.viewInsetsOf(context) + MediaQuery.paddingOf(context),
      child: MediaQuery.removeViewInsets(
        context: context,
        removeLeft: true,
        removeTop: true,
        removeRight: true,
        removeBottom: true,
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          removeTop: true,
          removeRight: true,
          removeBottom: true,
          child: Place(
            look: look,
            child: Surface(
              look: lookInside(look),
              open: widget.open,
              growth: widget.growth,
              isScrollable: widget.isScrollable,
              isPrimary: true,
              title: switch (title) {
                final title? => SurfaceTitle(title, style: titleStyle, gap: 8),
                null => null,
              },
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class _Alert<T> extends StatefulWidget {
  const _Alert({
    required this.title,
    required this.message,
    required this.content,
    required this.actions,
    required this.titleStyle,
  });

  final String title;
  final String? message;
  final Widget? content;
  final List<StyledAlertAction<T>> actions;
  final Style? titleStyle;

  /// Which action has the focus at the start: the important one, but not if it
  /// deletes something.
  int get _first {
    if (actions.isNotEmpty && !actions.last.isDestructiveAction) {
      return actions.length - 1;
    }
    return actions.indexWhere((action) => !action.isDestructiveAction);
  }

  @override
  State<_Alert<T>> createState() => _AlertState<T>();
}

class _AlertState<T> extends State<_Alert<T>> {
  final _firstNode = FocusNode(debugLabel: 'StyledAlertAction');

  @override
  void initState() {
    super.initState();
    // A text field in the content only asks for the focus after the first
    // frame. It should get it, so the action waits for that.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => scheduleMicrotask(() {
        if (mounted && _firstNode.context != null) {
          FocusScope.of(context).autofocus(_firstNode);
        }
      }),
    );
  }

  @override
  void dispose() {
    _firstNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _Alert(:title, :message, :content, :actions, :titleStyle) = widget;
    final base = BaseLook.of(context);
    final isPhone =
        RawWindowSizeClass.of(context) == RawWindowSizeClass.compact;
    return IntrinsicWidth(
      child: Above(
        texts: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SurfaceTitle(title, style: titleStyle),
            if (message case final message?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(message),
              ),
            if (content case final content?)
              Padding(padding: const EdgeInsets.only(top: 16), child: content),
          ],
        ),
        buttons: actions.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(top: 24),
                child: RawActionBar(
                  expanded: isPhone,
                  children: [
                    for (final (index, action) in actions.indexed)
                      _button(
                        context,
                        base,
                        action,
                        isLast: index == actions.length - 1,
                        node: index == widget._first ? _firstNode : null,
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _button(
    BuildContext context,
    BaseLook base,
    StyledAlertAction<T> action, {
    required bool isLast,
    required FocusNode? node,
  }) {
    void onPressed() => Navigator.pop(context, action.value);
    final child = Text(action.label);
    return switch ((isLast: isLast, isFinal: action.isDestructiveAction)) {
      (isLast: true, isFinal: false) => StyledButton(
        onPressed: onPressed,
        style: action.style,
        focusNode: node,
        child: child,
      ),
      (isLast: true, isFinal: true) => StyledButton.destructive(
        onPressed: onPressed,
        style: action.style,
        focusNode: node,
        child: child,
      ),
      (isLast: false, :final isFinal) => StyledButton.secondary(
        onPressed: onPressed,
        style: isFinal
            ? base
                  .destructiveTextOn(
                    ButtonBox.lookIn(
                      context,
                      const {},
                      kind: ButtonKind.secondary,
                      style: action.style,
                    ),
                  )
                  .merge(action.style)
            : action.style,
        focusNode: node,
        child: child,
      ),
    };
  }
}
