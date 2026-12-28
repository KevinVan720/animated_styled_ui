import 'dart:async';

import 'package:animated_styled_ui/src/chart_marks.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/components/progress_ring.dart';
import 'package:animated_styled_ui/src/floating_list.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/mentions_around.dart';
import 'package:animated_styled_ui/src/morphing.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/option_list.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Lets somebody mention something in a text field, such as people after an
/// "@", or choose something to do after a "/".
///
/// ```dart
/// final comment = RawMentionsController();
///
/// StyledMentions(
///   triggers: [
///     RawMentionTrigger(
///       '@',
///       label: 'People',
///       options: [
///         for (final person in team)
///           RawMentionOption('@${person.name}', value: person),
///       ],
///     ),
///   ],
///   child: StyledTextField(
///     labelText: 'Comment',
///     maxLines: null,
///     controller: comment,
///   ),
/// )
/// ```
///
/// After one of the signs, a list opens at that place in the text, and it gets
/// shorter while somebody types. What they choose is one piece of the text: the
/// cursor jumps over it, and one backspace takes all of it away.
///
/// The field needs a [RawMentionsController]. It knows all mentions in the text
/// and what they stand for, and with [RawMentionsController.startMention], a
/// button beside the field can also open the list.
///
/// If only a server knows all options, give the [RawMentionTrigger] a `search`.
/// An option can also open another list, or do something at once, see
/// [RawMentionOption.list] and [RawMentionOption.action].
class StyledMentions extends StatefulWidget {
  /// Creates the mentions of a text field.
  const StyledMentions({
    super.key,
    required this.triggers,
    this.colorOf,
    this.style,
    this.titleStyle,
    this.itemStyle,
    this.mentionStyle,
    required this.child,
  });

  /// The signs, and what there is to choose after each of them.
  final List<RawMentionTrigger> triggers;

  /// The color of each mention in the text. It is the one of its words, as
  /// readable as they have to be, and there is a little of it behind them.
  /// Without this, it is the accent color of the theme.
  final Color Function(RawMention mention)? colorOf;

  /// What the box around the options looks like, on top of
  /// [StyledThemeData.menu]. It is 280 wide, and its [Style.hidden] says how it
  /// opens. With a [Style.maxHeight], a long list scrolls earlier or later.
  final Style? style;

  /// What the title above the options looks like, on top of
  /// [StyledThemeData.commandGroup].
  final Style? titleStyle;

  /// What each option looks like, on top of [StyledThemeData.menuItem]. The
  /// one that the enter key takes is in the state [WidgetState.focused].
  final Style? itemStyle;

  /// What a mention looks like in the text, on top of
  /// [StyledThemeData.mention]. Its [Style.padding] is how far its box goes
  /// beyond the words, and doesn't move them.
  final Style? mentionStyle;

  /// What the field is in.
  final Widget child;

  @override
  State<StyledMentions> createState() => _StyledMentionsState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      IterableProperty<String>('triggers', [
        for (final trigger in triggers) trigger.sign,
      ]),
    );
  }
}

class _StyledMentionsState extends State<StyledMentions>
    with SingleTickerProviderStateMixin {
  /// Whether there is something to choose in the list, or an error.
  bool _hasContent = false;

  /// Whether somebody has already waited for a while.
  bool _isSlow = false;

  /// Where the text of the field is while the list is open, as seen from here.
  Matrix4? _placeOfText;

  /// What is behind the text in the field, if a field has told that.
  BaseLook? _inField;

  /// What the mentions look like there.
  late _Looks _looks;
  late ValueListenable<_Looks> _looksNow;

  /// Whether the [_looks] are those for the field.
  bool _isSettled = false;

  /// The mentions that somebody has seen so far.
  final _known = <_Key, RawMention>{};

  /// The text in the field, and how many mentions it had before it changed.
  RawMentionsController? _text;
  int _count = 0;

  /// Which one of them is the last new one, and how much of it is there.
  int? _newest;
  late final Glide _growth;

  @override
  void initState() {
    super.initState();
    _growth = Glide(vsync: this, places: const [1], padding: EdgeInsets.zero);
  }

  @override
  void dispose() {
    _text?.removeListener(_onText);
    _growth.dispose();
    super.dispose();
  }

  void _afterThis(VoidCallback change) => SchedulerBinding.instance
    ..addPostFrameCallback((_) {
      if (mounted) setState(change);
    })
    ..ensureVisualUpdate();

  void _onContent(BuildContext context) {
    if (_hasContent || FloatingListState.isClosing(context)) return;
    _hasContent = true;
    _afterThis(() {});
    _follow();
  }

  void _onClosed() => setState(() => _hasContent = _isSlow = false);

  /// Lets the list go along with its sign. ui_core only looks for that when it
  /// has something new, but the text can also move without that, for example
  /// because of another theme. So this looks at it after each frame.
  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_hasContent) return;
    final text = primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>()
        ?.renderEditable;
    final place = text?.getTransformTo(context.findRenderObject());
    if (place != _placeOfText) setState(() => _placeOfText = place);
    _follow();
  });

  void _onField(TextEditingController text, BaseLook inField) {
    if (text != _text && text is RawMentionsController) {
      _text?.removeListener(_onText);
      _text = text..addListener(_onText);
      _count = text.mentions.length;
      _newest = null;
    }
    _inField = inField;
    final looks = _findLooks();
    if (!_isSettled) {
      // Nobody has seen the ones before this.
      _looks = looks;
    } else if (looks == _looks) {
      return;
    }
    _afterThis(() {});
  }

  /// Lets a new mention grow.
  void _onText() {
    final RawMentionsController(:mentions, :selection) = _text!;
    if (mentions.length > _count) {
      // The cursor is behind it.
      _newest = mentions.lastIndexWhere(
        (mention) => mention.end <= selection.extentOffset,
      );
      _growth
        ..moveTo(const [0], EdgeInsets.zero, StyleMotion.none)
        ..moveTo(const [1], EdgeInsets.zero, slideIn(context, _looks.motion));
    } else if (mentions.length < _count) {
      _newest = null;
    }
    _count = mentions.length;
  }

  _Looks _findLooks() {
    final BuildContext context = this.context;
    final base = BaseLook.of(context);
    final inField =
        _inField ??
        base.inside(
          lookOf(
            context,
            base: base,
            plain: plainField(base, isWrong: false),
            kind: (theme) => theme.fields,
            part: (theme) => theme.textField,
          ),
        );
    return _Looks((mention) {
      final color = mention == null ? null : widget.colorOf?.call(mention);
      final readable = inField.readable(color ?? inField.accent);
      final box = Style(
        color: readable.withValues(alpha: inField.isDark ? 0.24 : 0.14),
      );
      return lookOf(
        context,
        base: inField,
        plain: Style(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          shape: base.corners(0.5),
          textStyle: TextStyle(
            color: inField.inside(box).readable(readable),
            fontWeight: FontWeight.w500,
          ),
          motion: base.motion,
        ).merge(box),
        part: (theme) => theme.mention,
        own: widget.mentionStyle,
      );
    }, _known.values);
  }

  /// What a mention looks like at the moment.
  Style _lookOf(RawMention mention) {
    _known[_keyOf(mention)] = mention;
    return (_isSettled ? _looksNow.value : _looks).of(mention);
  }

  Decoration _boxOf(RawMention mention) => _Box(
    this,
    mention,
    isNewest: switch (_newest) {
      null => false,
      final index => identical(_text!.mentions[index], mention),
    },
  );

  Widget _buildOption(
    BuildContext context,
    RawMentionOption option,
    Set<WidgetState> states,
  ) {
    _onContent(context);
    return OptionRow(
      // The next option doesn't turn into this one.
      key: ObjectKey(option),
      states: states,
      leading: option.leading,
      trailing: option.isList ? const StyledGlyph(RawGlyph.chevronEnd) : null,
      subtitle: option.subtitle,
      style: widget.itemStyle,
      child: Text(option.title),
    );
  }

  Widget _buildError(BuildContext context, RawSearchError error) {
    _onContent(context);
    return OptionsError(error, itemStyle: widget.itemStyle);
  }

  Widget _buildLoading(BuildContext context) => _Searching(
    itemStyle: widget.itemStyle,
    onSlow: () => setState(() => _isSlow = true),
  );

  @override
  Widget build(BuildContext context) {
    final isKnown = _isSettled;
    _looks = _findLooks();
    _isSettled = _inField != null;
    final width = MediaQuery.textScalerOf(context).scale(280);
    Style look(BuildContext context, RawPopoverSide? side) =>
        Style(width: width)
            .merge(optionsLook(context, side: side, own: widget.style));
    return MentionsAround(
      onField: _onField,
      child: FloatingList(
        look: look,
        isWaiting: !_hasContent && !_isSlow,
        onClosed: _onClosed,
        builder: (context, list) => Morphing(
          value: _looks,
          between: _Looks.between,
          motion: isKnown ? motionIn(context, _looks.motion) : StyleMotion.none,
          builder: (context, looks) {
            _looksNow = looks;
            return ListenableBuilder(
              listenable: looks,
              builder: (context, child) => RawMentions(
                triggers: widget.triggers,
                highlightFollowsPointer: true,
                maxHeight: look(context, null).maxHeight ?? 300,
                // The box has some space around it.
                gap: 0,
                surfaceBuilder: list.buildSurface,
                headerBuilder: (context, title) =>
                    OptionsTitle(title, style: widget.titleStyle),
                // Until the next options are there, the last ones stay.
                loadingBuilder: _hasContent ? null : _buildLoading,
                errorBuilder: _buildError,
                optionBuilder: _buildOption,
                pieceStyle: (mention) =>
                    _lookOf(mention).textStyle ?? const TextStyle(),
                pieceDecoration: _boxOf,
                piecePadding: paddingOf(context, looks.value.of(null)),
                child: child!,
              ),
              child: widget.child,
            );
          },
        ),
      ),
    );
  }
}

/// What stays the same about a mention wherever it is in the text.
typedef _Key = (String? sign, String text, Object? value);

_Key _keyOf(RawMention mention) => (mention.sign, mention.text, mention.value);

/// What the mentions in a field look like.
///
/// An app can say something else about them at any time. While they turn into
/// that, the looks before have to stay what they were. So these remember
/// everything that somebody has seen.
@immutable
class _Looks {
  _Looks(this._find, [Iterable<RawMention> known = const []]) {
    of(null);
    known.forEach(of);
  }

  final Style Function(RawMention? mention) _find;
  final _found = <_Key?, Style>{};

  /// What a [mention] looks like, or any that has no color of its own.
  Style of(RawMention? mention) =>
      _found[mention == null ? null : _keyOf(mention)] ??= _find(mention);

  /// How they change.
  StyleMotion get motion => of(null).motion ?? const StyleMotion.spring();

  static _Looks between(_Looks from, _Looks to, double t) =>
      _Looks((mention) => Style.lerp(from.of(mention), to.of(mention), t));

  /// Whether both agree about every mention that they know.
  @override
  bool operator ==(Object other) =>
      other is _Looks &&
      _found.entries.every(
        (look) => (other._found[look.key] ?? look.value) == look.value,
      );

  @override
  int get hashCode => of(null).hashCode;
}

/// The box behind the words of a mention. The newest one grows.
class _Box extends Decoration {
  const _Box(this.mentions, this.mention, {required this.isNewest});

  final _StyledMentionsState mentions;
  final RawMention mention;
  final bool isNewest;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _BoxPainter(this, onChanged);

  @override
  bool operator ==(Object other) =>
      other is _Box &&
      other.mentions == mentions &&
      _keyOf(other.mention) == _keyOf(mention) &&
      other.isNewest == isNewest;

  @override
  int get hashCode => Object.hash(mentions, _keyOf(mention), isNewest);
}

class _BoxPainter extends BoxPainter {
  _BoxPainter(this._box, super.onChanged) {
    _growth.addListener(_onGrowth);
  }

  final _Box _box;

  Glide get _growth => _box.mentions._growth;

  void _onGrowth() => onChanged?.call();

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final _Box(:mentions, :mention, :isNewest) = _box;
    final rect = offset & configuration.size!;
    final there = isNewest ? _growth.values.single : 1.0;
    final smaller = rect.shortestSide * 0.3 * (1 - there);
    paintMark(
      canvas,
      rect.deflate(smaller),
      mentions._lookOf(mention),
      opacity: there,
      direction: configuration.textDirection,
    );
  }

  @override
  void dispose() {
    _growth.removeListener(_onGrowth);
    super.dispose();
  }
}

/// What the list says while a server looks for the first options. If it is
/// quick, nobody has to see this.
class _Searching extends StatefulWidget {
  const _Searching({required this.itemStyle, required this.onSlow});

  final Style? itemStyle;
  final VoidCallback onSlow;

  @override
  State<_Searching> createState() => _SearchingState();
}

class _SearchingState extends State<_Searching> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 400), () => widget.onSlow());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OptionsNote(
    RawWidgetsLocalizations.of(context).loadingLabel,
    leading: const StyledProgressRing(
      style: Style(width: 14, height: 14, side: BorderSide(width: 2)),
      fillStyle: Style(side: BorderSide(width: 2)),
    ),
    itemStyle: widget.itemStyle,
  );
}
