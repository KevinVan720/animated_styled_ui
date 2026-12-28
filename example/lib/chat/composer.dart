import 'dart:async';
import 'dart:math';

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../looks/shades.dart' show readable;
import '../scenes/scene.dart';
import 'daisy.dart';
import 'drawing.dart';
import 'messages.dart' show timeOf;

/// Where somebody writes, picks something, or speaks: then the button grows into
/// a bar with the recording.
class Composer extends StatefulWidget {
  const Composer({super.key, required this.daisy, required this.voice});

  final Daisy daisy;

  /// How loud it is right now, from 0 to 1, or null if nobody records anything.
  final ValueNotifier<double?> voice;

  @override
  State<Composer> createState() => _ComposerState();
}

enum _Can { speak, send, stop }

class _ComposerState extends State<Composer> {
  static const _size = 48.0;
  static const _each = Duration(milliseconds: 100);

  final _text = RawMentionsController();
  final _field = FocusNode(), _button = FocusNode();
  Timer? _clock;
  var _levels = <double>[];

  bool get _isRecording => _clock != null;

  Duration get _recorded => _each * _levels.length;

  @override
  void dispose() {
    _clock?.cancel();
    _text.dispose();
    _field.dispose();
    _button.dispose();
    super.dispose();
  }

  /// What can be read on the bar, which looks like a button.
  Color get _onBar =>
      StyledTheme.of(context).button?.textStyle?.color ?? context.onAccent;

  /// Everything that Daisy knows, for somebody who doesn't know that. The shapes
  /// look like what comes then, also if a color is already in the text.
  List<RawMentionTrigger> get _triggers => [
    RawMentionTrigger(
      '/',
      label: 'Shapes',
      options: [
        for (final kind in Kind.values)
          RawMentionOption(
            kind.name,
            title: kind.title,
            leading: switch (widget.daisy.preview(
              '${colorIn(_text.text) ?? ''} ${kind.name}',
            )) {
              final drawing? => SmallDrawing(drawing),
              null => null,
            },
          ),
      ],
    ),
    RawMentionTrigger(
      '#',
      label: 'Colors',
      options: [
        for (final MapEntry(key: name, value: color) in colors.entries)
          RawMentionOption(
            name,
            title: '${name[0].toUpperCase()}${name.substring(1)}',
            leading: StyledContainer(
              style: Style(
                width: 18,
                height: 18,
                color: color,
                shape: const CircleBorder(),
              ),
            ),
          ),
      ],
    ),
  ];

  void _send([String? _]) {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    widget.daisy.read(text);
    // Somebody can go on writing. But a keyboard on the screen would cover what
    // Daisy says.
    if (MediaQuery.viewInsetsOf(context).bottom == 0) _field.requestFocus();
  }

  void _record() {
    _levels = [];
    _clock = Timer.periodic(_each, (_) => _listen());
    setState(() {});
    // So the escape key works here, also for somebody with a mouse.
    _button.requestFocus();
    widget.voice.value = 0;
  }

  /// This is only an example, so it makes up a voice. An app would ask the
  /// microphone here.
  void _listen() {
    final time = _levels.length / 10;
    final word = max(0, sin(time * 2.3) + 0.6 * sin(time * 4.1 + 1));
    final level = 0.08 + 0.56 * word * (0.55 + 0.45 * sin(time * 23).abs());
    setState(() => _levels.add(level.clamp(0, 1)));
    widget.voice.value = _levels.last;
  }

  void _endRecording({required bool sends}) {
    _clock?.cancel();
    setState(() => _clock = null);
    widget.voice.value = null;
    if (sends && _levels.isNotEmpty) {
      widget.daisy.hear(Spoken(_levels, _recorded));
    }
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      if (_isRecording)
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            _endRecording(sends: false),
    },
    child: ListenableBuilder(
      listenable: Listenable.merge([widget.daisy, _text]),
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) => Stack(
          alignment: AlignmentDirectional.bottomEnd,
          children: [
            StyledContainer(
              style: Style(opacity: _isRecording ? 0 : 1),
              child: IgnorePointer(
                ignoring: _isRecording,
                child: ExcludeFocus(
                  excluding: _isRecording,
                  child: ExcludeSemantics(
                    excluding: _isRecording,
                    child: _writing(context),
                  ),
                ),
              ),
            ),
            _recording(context, constraints.maxWidth),
            _buttonFor(context),
          ],
        ),
      ),
    ),
  );

  Widget _writing(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 8,
    children: [
      // It turns into its menu.
      StyledMenuButton.icon(
        morphs: true,
        icon: const Icon(Icons.add),
        semanticLabel: 'Pick a shape',
        placement: const RawPopoverPlacement(
          side: RawPopoverSide.above,
          align: RawPopoverAlign.start,
        ),
        style: const Style(minWidth: _size, minHeight: _size),
        items: [
          for (final kind in Kind.values)
            StyledMenuItem(
              label: kind.title,
              icon: SmallDrawing(
                Drawing(kind, color: kind.color, points: kind.points),
              ),
              onPressed: () => widget.daisy.read(wishFor(kind, kind.color)),
            ),
        ],
      ),
      Expanded(
        child: StyledMentions(
          triggers: _triggers,
          colorOf: (mention) => colors[mention.text] ?? context.accent,
          child: StyledTextField(
            controller: _text,
            focusNode: _field,
            hintText: 'Ask for a shape, or type /',
            suggestion: widget.daisy.endingOf(_text.text),
            semanticLabel: 'Message',
            minLines: 1,
            maxLines: 4,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: _send,
            style: const Style(minHeight: _size),
          ),
        ),
      ),
      const SizedBox(width: _size),
    ],
  );

  /// The bar comes out of the button, with the same look. In the end, it is as
  /// wide as all of this.
  Widget _recording(BuildContext context, double width) {
    final theme = StyledTheme.of(context);
    final onBar = _onBar;
    return StyledContainer(
      hidden: !_isRecording,
      style:
          Style(
                color: context.accent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(theme.cornerRadius ?? 10),
                ),
              )
              .merge(theme.button)
              .merge(
                Style(
                  width: width,
                  height: _size,
                  padding: EdgeInsets.zero,
                  textStyle: TextStyle(color: onBar),
                  clipBehavior: Clip.antiAlias,
                  motion: const StyleMotion.spring(
                    duration: Duration(milliseconds: 460),
                    bounce: 0.12,
                  ),
                  hidden: const Style(width: _size),
                ),
              ),
      // All of it is at its place from the start, and the bar uncovers it.
      child: OverflowBox(
        alignment: AlignmentDirectional.centerEnd,
        minWidth: width,
        maxWidth: width,
        child: Row(
          spacing: 8,
          children: [
            StyledIconButton(
              icon: const Icon(Icons.close),
              semanticLabel: 'Cancel',
              onPressed: () => _endRecording(sends: false),
              style: Style(
                minWidth: _size,
                minHeight: _size,
                color: onBar.withValues(alpha: 0),
                textStyle: TextStyle(color: onBar),
              ),
            ),
            Expanded(
              child: StyledSoundBars.recording(
                _levels.lastOrNull ?? 0,
                barStyle: Style(
                  color: onBar,
                  selected: Style(color: onBar),
                ),
              ),
            ),
            StyledCounter(_recorded.inSeconds, format: timeOf),
            const SizedBox(width: _size),
          ],
        ),
      ),
    );
  }

  Widget _buttonFor(BuildContext context) {
    final can = _isRecording || _text.text.trim().isNotEmpty
        ? _Can.send
        : widget.daisy.isBusy
        ? _Can.stop
        : _Can.speak;
    final (label, icon, onPressed) = switch (can) {
      _Can.speak => ('Speak', Icons.mic_none, _record),
      _Can.stop => ('Stop', Icons.stop_rounded, widget.daisy.stop),
      _Can.send => (
        'Send',
        Icons.arrow_upward,
        _isRecording ? () => _endRecording(sends: true) : _send,
      ),
    };
    return StyledButton(
      focusNode: _button,
      onPressed: onPressed,
      semanticLabel: label,
      style: Style(
        width: _size,
        height: _size,
        minWidth: 0,
        padding: EdgeInsets.zero,
        // On the bar, it is the other way round.
        color: _isRecording ? _onBar : null,
        textStyle: _isRecording
            ? TextStyle(color: readable(context.accent, on: _onBar))
            : null,
      ),
      child: StyledSwap(
        value: icon,
        // The button is as large as ever, also with large letters.
        builder: (context, icon) =>
            Icon(icon, size: 24, applyTextScaling: false),
      ),
    );
  }
}
