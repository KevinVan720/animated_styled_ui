part of '../stint_styled.dart';

/// Messages, and the field for the next one below them. Both have their margins
/// in here, so they begin and end at the same places.
class _TalkFrame extends StatelessWidget {
  const _TalkFrame({
    required this.talk,
    required this.field,
    this.isBeside = false,
  });

  final Widget talk, field;

  /// Whether something else is at the end of it, such as what a project is about.
  final bool isBeside;

  /// The space after both. On the side of something else, that is only as much as
  /// the scrollbar needs.
  static double endOf({required bool isBeside}) => isBeside ? 12 : _margin;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: talk),
      SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            _margin,
            10,
            endOf(isBeside: isBeside),
            14,
          ),
          child: field,
        ),
      ),
    ],
  );
}

/// Where somebody writes a message. Its button sends that, or listens as long as
/// there is nothing to send.
class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    this.focusNode,
    required this.hint,
    required this.triggers,
    required this.onSend,
    this.onVoice,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;

  /// What can be mentioned, such as a person after `@`.
  final List<RawMentionTrigger> triggers;

  final ValueChanged<String> onSend;

  /// Starts to listen. Without this, there is only a button that sends.
  final VoidCallback? onVoice;

  /// How high the field is with one line, and how wide its button.
  static const height = 48.0;

  void _send() {
    final TextEditingValue(:text, :composing) = controller.value;
    // Somebody is still choosing a letter, as in Chinese.
    if (composing.isValid && !composing.isCollapsed) return;
    if (text.trim().isEmpty) return;
    controller.clear();
    onSend(text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final field = RawEnterToSend(
      controller: controller,
      onSend: _send,
      child: StyledTextField(
        controller: controller,
        focusNode: focusNode,
        hintText: hint,
        semanticLabel: hint,
        minLines: 1,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        textCapitalization: TextCapitalization.sentences,
        style: const Style(minHeight: height),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        Expanded(
          child: triggers.isEmpty
              ? field
              : StyledMentions(triggers: triggers, child: field),
        ),
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) {
            final isEmpty = value.text.trim().isEmpty;
            final speaks = isEmpty && onVoice != null;
            return StyledButton(
              semanticLabel: speaks ? words.voiceMessage : words.send,
              onPressed: speaks
                  ? onVoice
                  : isEmpty
                  ? null
                  : _send,
              style: const Style(
                width: height,
                height: height,
                minWidth: 0,
                padding: EdgeInsets.zero,
              ),
              child: StyledSwap(
                value: speaks ? LucideIcons.mic : LucideIcons.arrowUp,
                builder: (context, sign) =>
                    Icon(sign, size: 22, applyTextScaling: false),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Listens in the place of a [_Composer]. It grows out of the button of that,
/// with the same look.
class _Recording extends StatelessWidget {
  const _Recording({
    required this.level,
    required this.length,
    required this.onCancel,
    required this.onSend,
  });

  /// How loud it is right now, from 0 to 1.
  final double level;

  /// For how long it has listened, as a text.
  final String length;

  final VoidCallback onCancel, onSend;

  static const _size = _Composer.height;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final (_, onBar) = context.accent;
    Widget button(StudioSign sign, String label, VoidCallback onPressed) =>
        StyledIconButton(
          icon: Icon(_signs[sign], size: 20, applyTextScaling: false),
          semanticLabel: label,
          onPressed: onPressed,
          style: Style(
            minWidth: _size,
            minHeight: _size,
            color: onBar.withValues(alpha: 0),
            textStyle: TextStyle(color: onBar),
          ),
        );
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: AlignmentDirectional.centerEnd,
        heightFactor: 1,
        child: StyledContainer(
          style: context.buttonLook.merge(
            Style(
              width: constraints.maxWidth,
              height: _size,
              padding: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              hidden: const Style(width: _size),
            ),
          ),
          // Everything is at its place from the start, and the bar uncovers it.
          child: OverflowBox(
            alignment: AlignmentDirectional.centerEnd,
            minWidth: constraints.maxWidth,
            maxWidth: constraints.maxWidth,
            child: Row(
              spacing: 8,
              children: [
                button(StudioSign.close, words.cancel, onCancel),
                Expanded(
                  child: StyledSoundBars.recording(
                    level,
                    barStyle: Style(
                      color: onBar,
                      selected: Style(color: onBar),
                    ),
                  ),
                ),
                Text(length, style: _digits),
                StyledIconButton(
                  icon: const Icon(
                    LucideIcons.arrowUp,
                    size: 22,
                    applyTextScaling: false,
                  ),
                  semanticLabel: words.send,
                  onPressed: onSend,
                  style: Style(
                    minWidth: _size,
                    minHeight: _size,
                    color: onBar.withValues(alpha: 0),
                    textStyle: TextStyle(color: onBar),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A message that somebody has spoken.
class _Voice extends StatelessWidget {
  const _Voice({
    required this.levels,
    required this.position,
    required this.length,
    required this.isPlaying,
    required this.onPlay,
    required this.onSeek,
  });

  final List<double> levels;
  final Duration position, length;
  final bool isPlaying;
  final VoidCallback onPlay;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return StyledCard(
      style: const Style(padding: EdgeInsetsDirectional.fromSTEB(6, 6, 14, 6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          StyledButton(
            semanticLabel: isPlaying ? words.pause : words.play,
            onPressed: onPlay,
            style: const Style(
              width: 36,
              height: 36,
              minWidth: 0,
              padding: EdgeInsets.zero,
            ),
            child: PlayPause(isPlaying: isPlaying, size: 20),
          ),
          Flexible(
            child: SizedBox(
              width: 180,
              child: StyledSoundBars(
                levels: levels,
                position: position,
                duration: length,
                onSeek: onSeek,
                semanticLabel: words.voiceMessage,
              ),
            ),
          ),
          Text(
            words.playLength(length),
            style: context.kit.text(context).small,
          ),
        ],
      ),
    );
  }
}

const _digits = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
