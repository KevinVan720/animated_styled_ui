import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/empty_state.dart';
import 'package:animated_styled_ui/src/components/progress_ring.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_ui/src/tone.dart';
import 'package:animated_styled_ui/src/tone_icon.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart' show RawWidgetsLocalizations;

/// Says that something loads or has failed, in the place where it will be.
///
/// ```dart
/// switch (photos) {
///   Loading() => const StyledStatusView.loading(),
///   Failed() => StyledStatusView.error(
///     title: 'The photos could not be loaded',
///     message: 'Please check your connection.',
///     onRetry: load,
///   ),
///   Loaded(:final all) => StyledStatusView.content(child: PhotoGrid(all)),
/// }
/// ```
///
/// One of them fades into the next one, and its place gets as large as that.
/// This also works for the [StyledStatusView.content], so nothing jumps when it
/// is finally there. A screen reader says at once what has happened.
///
/// For a list with nothing in it, there is a [StyledEmptyState]. For a smaller
/// part of something, use a [StyledProgressRing] or a `StyledSkeleton`.
class StyledStatusView extends StatelessWidget {
  /// Says anything about it, for example that nobody may see it.
  const StyledStatusView({
    super.key,
    this.icon,
    required String this.title,
    this.message,
    this.actions = const [],
    this.style,
    this.titleStyle,
  }) : _kind = _Kind.other,
       onRetry = null,
       child = null;

  /// Says that it loads, with a [StyledProgressRing].
  ///
  /// Without a [title], a screen reader says "Loading" in its own language.
  const StyledStatusView.loading({
    super.key,
    this.title,
    this.message,
    this.actions = const [],
    this.style,
    this.titleStyle,
  }) : _kind = _Kind.loading,
       icon = null,
       onRetry = null,
       child = null;

  /// Says that something went wrong. It is in the state [WidgetState.error].
  const StyledStatusView.error({
    super.key,
    this.icon,
    required String this.title,
    this.message,
    this.onRetry,
    this.actions = const [],
    this.style,
    this.titleStyle,
  }) : _kind = _Kind.error,
       child = null;

  /// Shows what has loaded.
  const StyledStatusView.content({super.key, required Widget this.child})
    : _kind = _Kind.content,
      icon = null,
      title = null,
      message = null,
      onRetry = null,
      actions = const [],
      style = null,
      titleStyle = null;

  final _Kind _kind;

  /// What is above the title, such as an [Icon]. For an error, there is already
  /// one.
  final Widget? icon;

  /// What has happened.
  final String? title;

  /// Why that is, or what somebody can do about it.
  final String? message;

  /// Called by a button that says "Try again" in the language of the app.
  /// Without it, there is no such button.
  final VoidCallback? onRetry;

  /// More buttons below the texts.
  final List<Widget> actions;

  /// What the box around all of that looks like, on top of
  /// [StyledThemeData.emptyState].
  final Style? style;

  /// What the title looks like, on top of [StyledThemeData.emptyStateTitle].
  final Style? titleStyle;

  /// What has loaded.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    return Changing(
      value: _kind,
      motion: BaseLook.of(context).slowMotion,
      child:
          child ??
          EmptyPlace(
            icon: switch (_kind) {
              // The texts already say that it loads.
              _Kind.loading => const ExcludeSemantics(
                child: StyledProgressRing(),
              ),
              _Kind.error => icon ?? ToneIcon.of(StyledTone.error),
              _ => icon,
            },
            title: title,
            message: message,
            actions: [
              if (onRetry case final onRetry?)
                StyledButton.secondary(
                  onPressed: onRetry,
                  child: Text(words.retryButtonLabel),
                ),
              ...actions,
            ],
            states: {if (_kind == _Kind.error) WidgetState.error},
            isNews: true,
            semanticLabel: title == null ? words.loadingLabel : null,
            style: style,
            titleStyle: titleStyle,
          ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<_Kind>('kind', _kind))
      ..add(StringProperty('title', title, defaultValue: null))
      ..add(StringProperty('message', message, defaultValue: null));
  }
}

/// What a [StyledStatusView] is about.
enum _Kind { other, loading, error, content }
