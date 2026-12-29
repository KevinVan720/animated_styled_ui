import 'dart:math' show min;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/changing_parts.dart';
import 'package:animated_styled_ui/src/come_and_go.dart';
import 'package:animated_styled_ui/src/components/button.dart';
import 'package:animated_styled_ui/src/components/field.dart';
import 'package:animated_styled_ui/src/components/progress_bar.dart';
import 'package:animated_styled_ui/src/dashed_border.dart';
import 'package:animated_styled_ui/src/field_box.dart';
import 'package:animated_styled_ui/src/glyphs.dart';
import 'package:animated_styled_ui/src/grown.dart';
import 'package:animated_styled_ui/src/inner_button.dart';
import 'package:animated_styled_ui/src/known.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/options.dart';
import 'package:animated_styled_ui/src/outer_button.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/text_size.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// One of the files in a [StyledFileUpload].
@immutable
class StyledUploadFile {
  /// Creates a file.
  const StyledUploadFile({
    required this.name,
    this.bytes,
    this.detailText,
    this.progress,
    this.errorText,
    this.leading,
    this.onPressed,
  });

  /// What the file is called.
  final String name;

  /// How large it is. This is below its name.
  final int? bytes;

  /// What is below its name instead of its size, such as "1.2 MB · Maya".
  final String? detailText;

  /// How much of it has arrived, from 0 to 1. There is a bar for this until all
  /// of it is there. Without this, there is none.
  final double? progress;

  /// What went wrong with it. This replaces what is below its name, and its
  /// progress.
  final String? errorText;

  /// What is at the start of its row, such as a small picture. Without this, it
  /// is the icon of a file.
  final Widget? leading;

  /// Opens the file. With this, its whole row is a button.
  final VoidCallback? onPressed;
}

/// A box for files, with a button to choose them, and a list of those that are
/// there.
///
/// ```dart
/// StyledFileUpload(
///   labelText: 'Photos',
///   hintText: 'Drop your photos here',
///   buttonLabel: 'Choose photos',
///   onPressed: choosePhotos,
///   files: [
///     for (final photo in photos)
///       StyledUploadFile(name: photo.name, progress: photo.progress),
///   ],
///   onRemoved: (file) => removePhoto(file.name),
/// )
/// ```
///
/// Your app opens the files of the device, sends them somewhere, and says when
/// somebody holds one over the box. There are packages for that, such as
/// `file_selector` and `desktop_drop`.
///
/// In a form, put it in a [RawFormField], like a `StyledSelect`.
class StyledFileUpload extends StatelessWidget {
  /// Creates a box for files.
  const StyledFileUpload({
    super.key,
    required this.onPressed,
    required this.buttonLabel,
    this.isDragging = false,
    this.files = const [],
    this.onRemoved,
    this.labelText,
    this.hintText,
    this.helperText,
    this.errorText,
    this.required = false,
    this.style,
    this.hintStyle,
    this.buttonStyle,
    this.fileStyle,
    this.labelStyle,
    this.helperStyle,
    this.semanticLabel,
    this.focusNode,
  });

  /// Lets somebody choose a file. This is called after a tap on the button, or
  /// anywhere else in the box. Without it, both are disabled.
  final VoidCallback? onPressed;

  /// What is on the button.
  final String buttonLabel;

  /// Whether somebody holds a file over the box. Then it is in the state
  /// [WidgetState.dragged].
  final bool isDragging;

  /// The files that are there.
  ///
  /// If two of them have the same name, the first one of both is still the same
  /// after a change.
  final List<StyledUploadFile> files;

  /// Called when somebody wants to remove a file. Without it, there is no
  /// button for that.
  final ValueChanged<StyledUploadFile>? onRemoved;

  /// What the files are for. It is above the box.
  final String? labelText;

  /// What is in the box above the button.
  final String? hintText;

  /// What helps to choose, such as how large a file can be. It is below the
  /// box.
  final String? helperText;

  /// What is wrong. Then this replaces the [helperText].
  final String? errorText;

  /// Whether there has to be a file. Then the label has an asterisk, and a
  /// screen reader says it.
  final bool required;

  /// What the box looks like, on top of [StyledThemeData.dropZone].
  ///
  /// Its [Style.painter] is a [DashedBorder]. With `const StylePainter()`, the
  /// border has no gaps.
  final Style? style;

  /// What the hint and the icon above it look like, on top of
  /// [StyledThemeData.fieldHint].
  final Style? hintStyle;

  /// What the button looks like, on top of [StyledThemeData.secondaryButton].
  final Style? buttonStyle;

  /// What the row of a file looks like, on top of
  /// [StyledThemeData.uploadFile]. If something is wrong with the file, it is
  /// in the state [WidgetState.error]. If somebody can open it, it also has the
  /// states of a button.
  final Style? fileStyle;

  /// What the label looks like, on top of [StyledThemeData.fieldLabel].
  final Style? labelStyle;

  /// What the help and the error look like, on top of
  /// [StyledThemeData.fieldHelper]. An error is in the state
  /// [WidgetState.error].
  ///
  /// What is below the name of a file has the same letters.
  final Style? helperStyle;

  /// What a screen reader calls the box, if there is no [labelText].
  final String? semanticLabel;

  /// The focus of the button.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => LimitedBox(
    maxWidth: Place.fieldWidth,
    child: OwnFocus(
      given: focusNode,
      builder: (context, node) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StyledField(
            labelText: labelText,
            helperText: helperText,
            errorText: errorText,
            required: required,
            enabled: onPressed != null,
            focusNode: node,
            labelStyle: labelStyle,
            helperStyle: helperStyle,
            semanticLabel: semanticLabel,
            child: _DropZone(this, node),
          ),
          _Files(this, node),
        ],
      ),
    ),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty('enabled', value: onPressed != null, ifFalse: 'disabled'),
      )
      ..add(FlagProperty('isDragging', value: isDragging, ifTrue: 'dragging'))
      ..add(IterableProperty('files', files.map((file) => file.name)));
  }
}

/// The box with the button.
class _DropZone extends StatefulWidget {
  const _DropZone(this.upload, this.focusNode);

  final StyledFileUpload upload;
  final FocusNode focusNode;

  @override
  State<_DropZone> createState() => _DropZoneState();
}

class _DropZoneState extends State<_DropZone> {
  bool _isHovered = false, _isPressed = false;

  /// Whether a finger is on the button. Then only the button shows that.
  bool _isOnButton = false;

  @override
  Widget build(BuildContext context) {
    final StyledFileUpload(
      :onPressed,
      :buttonLabel,
      :isDragging,
      :hintText,
      :style,
      :hintStyle,
      :buttonStyle,
    ) = widget.upload;
    final base = BaseLook.of(context), isEnabled = onPressed != null;
    final states = {
      if (isEnabled && _isHovered) WidgetState.hovered,
      if (isEnabled && _isPressed) WidgetState.pressed,
      if (isDragging) WidgetState.dragged,
      if (RawInputDecorator.isErrorOf(context)) WidgetState.error,
      if (!isEnabled) WidgetState.disabled,
    };
    BorderSide line(Color color) => BorderSide(color: color, width: 1.5);
    final look = lookOf(
      context,
      base: base,
      plain: Style(
        padding: const EdgeInsets.all(20),
        childAlignment: Alignment.center,
        color: base.tint(0),
        shape: base.corners(),
        side: line(base.tint(0.5)),
        painter: const DashedBorder(),
        textAlign: TextAlign.center,
        motion: base.motion,
        hovered: Style(side: line(base.tint(0.75))),
        pressed: Style(color: base.tint(0.05)),
        dragged: Style(
          color: base.accent.withValues(alpha: 0.08),
          side: line(base.accentLine),
        ),
        // While somebody holds a file, it is more important where that goes.
        error: isDragging ? null : Style(side: line(base.error)),
        // Everything in it fades by itself.
        disabled: Style(side: line(base.tint(0.2))),
      ),
      part: (theme) => theme.dropZone,
      own: style,
      states: states,
      answersTo: answersToAll,
    );
    final inside = base.inside(look);
    final hintLook = lookOf(
      context,
      base: inside,
      plain: plainHint(inside).merge(
        const Style(
          padding: EdgeInsets.only(bottom: 14),
          disabled: BaseLook.disabled,
        ),
      ),
      part: (theme) => theme.fieldHint,
      own: hintStyle,
      states: states,
    );
    return Place(
      look: look,
      usualWidth: Place.fieldWidth,
      child: MouseRegion(
        cursor: isEnabled
            ? WidgetStateMouseCursor.adaptiveClickable
            : MouseCursor.defer,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        // It is large, so nobody should have to aim at the button. A screen
        // reader only needs that one.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: onPressed,
          onTapDown: (_) => setState(() => _isPressed = !_isOnButton),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          child: Part(
            look: lookInside(look, isWide: true),
            states: states,
            ground: inside.page,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Part(
                  look: hintLook,
                  states: states,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Builder(
                        builder: (context) => StyledGlyph(
                          RawGlyph.upload,
                          size: 1.7 * (lettersOf(context).fontSize ?? 14),
                        ),
                      ),
                      Changing(
                        value: hintText,
                        motion: hintLook.motion,
                        child: hintText == null
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(hintText),
                              ),
                      ),
                    ],
                  ),
                ),
                Listener(
                  onPointerDown: (_) => _isOnButton = true,
                  onPointerUp: (_) => _isOnButton = false,
                  onPointerCancel: (_) => _isOnButton = false,
                  child: StyledButton.secondary(
                    onPressed: onPressed,
                    focusNode: widget.focusNode,
                    style: buttonStyle,
                    child: Text(buttonLabel),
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

/// A file, which is still the same one after a change: its name, and how many
/// files before it have the same one.
typedef _FileId = (String name, int before);

/// The focus of a row that opens its file, and of the button that removes it.
typedef _FileNodes = ({FocusNode row, FocusNode cross});

/// The files below the box.
class _Files extends StatefulWidget {
  const _Files(this.upload, this.focusNode);

  final StyledFileUpload upload;

  /// The focus of the button in the box.
  final FocusNode focusNode;

  @override
  State<_Files> createState() => _FilesState();
}

class _FilesState extends State<_Files> {
  late List<_FileId> _ids = _findIds();

  final _nodes = <_FileId, _FileNodes>{};

  List<_FileId> _findIds() {
    final counts = <String, int>{};
    return [
      for (final StyledUploadFile(:name) in widget.upload.files)
        (name, (counts[name] = (counts[name] ?? 0) + 1) - 1),
    ];
  }

  _FileNodes _nodesOf(_FileId id) => _nodes[id] ??= (
    row: FocusNode(debugLabel: 'Open ${id.$1}'),
    cross: FocusNode(debugLabel: 'Remove ${id.$1}'),
  );

  @override
  void didUpdateWidget(_Files oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = _ids;
    _ids = _findIds();
    final index = before.indexWhere(
      (id) => switch (_nodes[id]) {
        (:final row, :final cross) => row.hasFocus || cross.hasFocus,
        null => false,
      },
    );
    if (index < 0 || _ids.contains(before[index])) return;
    // The button that somebody has just used is gone. So the next one gets the
    // focus, or else the tab key would start at the top of the page again.
    final StyledFileUpload(:files, :onRemoved) = widget.upload;
    final next = min(index, _ids.length - 1);
    final nodes = next < 0 ? null : _nodesOf(_ids[next]);
    final row = next < 0 || files[next].onPressed == null ? null : nodes?.row;
    final cross = onRemoved == null ? null : nodes?.cross;
    final wasOnCross = _nodes[before[index]]!.cross.hasFocus;
    ((wasOnCross ? cross ?? row : row ?? cross) ?? widget.focusNode)
        .requestFocus();
  }

  @override
  void dispose() {
    for (final (:row, :cross) in _nodes.values) {
      row.dispose();
      cross.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StyledFileUpload(:files, :onRemoved, :fileStyle, :helperStyle) =
        widget.upload;
    return ComeAndGo(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, file) in files.indexed)
          _FileRow(
            key: PartKey(_ids[index]),
            file: file,
            onRemoved: onRemoved == null ? null : () => onRemoved(file),
            nodes: _nodesOf(_ids[index]),
            style: fileStyle,
            helperStyle: helperStyle,
          ),
      ],
    );
  }
}

class _FileRow extends StatefulWidget {
  const _FileRow({
    super.key,
    required this.file,
    required this.onRemoved,
    required this.nodes,
    required this.style,
    required this.helperStyle,
  });

  final StyledUploadFile file;
  final VoidCallback? onRemoved;
  final _FileNodes nodes;
  final Style? style, helperStyle;

  @override
  State<_FileRow> createState() => _FileRowState();
}

class _FileRowState extends State<_FileRow> {
  /// The box moves on if it turns into a button, such as when all of the file
  /// has arrived.
  final _box = GlobalKey();
  final _opener = Opener();

  /// Whether a mouse is on the cross. Then only the cross shows that.
  bool _isOnCross = false;

  @override
  Widget build(BuildContext context) {
    final facts = {if (widget.file.errorText != null) WidgetState.error};
    return Place(
      look: _lookIn(context, facts),
      usualWidth: Place.fieldWidth,
      child: switch (widget.file.onPressed) {
        final onPressed? => OuterButton(
          onPressed: onPressed,
          focusNode: widget.nodes.row,
          opener: _opener,
          builder: (context, states) => _buildBox(context, {
            ...facts,
            ...states.difference({if (_isOnCross) WidgetState.hovered}),
          }),
        ),
        null => _buildBox(context, facts),
      },
    );
  }

  Style _lookIn(BuildContext context, Set<WidgetState> states) {
    final base = BaseLook.of(context);
    return lookOf(
      context,
      base: base,
      plain: Style(
        minHeight: base.target + 4,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        childAlignment: AlignmentDirectional.centerStart,
        color: base.raised,
        shape: base.corners(),
        side: BorderSide(color: base.tint(0.12)),
        motion: base.motion,
        focused: base.focusLine(),
        error: Style(side: BorderSide(color: base.error)),
      ),
      kind: (theme) => theme.boxes,
      part: (theme) => theme.uploadFile,
      own: widget.style,
      states: states,
      answersTo: answersToPress,
    );
  }

  Widget _buildBox(BuildContext context, Set<WidgetState> states) {
    final _FileRow(:file, :onRemoved, :nodes, :helperStyle) = widget;
    final StyledUploadFile(
      :name,
      :bytes,
      :detailText,
      :progress,
      :errorText,
      :leading,
    ) = file;
    final words = RawWidgetsLocalizations.of(context);
    final isWrong = errorText != null, isButton = file.onPressed != null;
    final look = _lookIn(context, states);
    final inside = BaseLook.of(context).inside(look);
    final Style(:textStyle, :motion) = lookOf(
      context,
      base: inside,
      plain: plainNote(inside),
      part: (theme) => theme.fieldHelper,
      own: helperStyle,
      states: states,
    );
    final note =
        errorText ??
        detailText ??
        (bytes == null ? null : words.formatFileSize(bytes));
    final share = switch (known(progress)) {
      final share? when share < 1 && !isWrong => share,
      _ => null,
    };
    return FieldBox(
      key: _box,
      look: look,
      states: states,
      opener: _opener,
      leading: leading ?? const StyledGlyph(StyledGlyph.file),
      trailing: InnerButtons([
        MouseRegion(
          onEnter: (_) => setState(() => _isOnCross = true),
          onExit: (_) => setState(() => _isOnCross = false),
          child: ComeAndGo(
            direction: Axis.horizontal,
            children: [
              if (onRemoved != null)
                InnerButton(
                  key: const PartKey('remove'),
                  icon: const StyledGlyph(RawGlyph.close),
                  semanticLabel: '${words.tagInputDeleteLabel} $name',
                  onPressed: onRemoved,
                  focusNode: nodes.cross,
                ),
            ],
          ),
        ),
      ]),
      child: Semantics(
        // All of this is what a button is called. A row that is no button needs
        // something that a screen reader can find.
        container: !isButton,
        // Nobody waits at the row until something goes wrong with it.
        liveRegion: isWrong,
        value: share == null ? null : words.formatPercent(share),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _FileName(name),
            ComeAndGo(
              children: [
                if (note != null)
                  Part(
                    key: const PartKey('note'),
                    look: Style(textStyle: textStyle, motion: motion),
                    child: Changing(
                      value: ChangingText.wordsIn(note),
                      motion: motion,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        heightFactor: 1,
                        child: Text(note),
                      ),
                    ),
                  ),
                if (share != null)
                  Padding(
                    key: const PartKey('progress'),
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    child: ExcludeSemantics(
                      child: StyledProgressBar(value: share),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The name of a file, in the order of its own letters.
///
/// In an app from right to left, "beach (2).jpg" would be "jpg.(2) beach".
class _FileName extends StatelessWidget {
  const _FileName(this.name);

  final String name;

  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _rightToLeft = RegExp(
    '[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]',
  );

  @override
  Widget build(BuildContext context) => Text(
    name,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    textDirection: switch (_letter.firstMatch(name)?[0]) {
      null => null,
      final letter when _rightToLeft.hasMatch(letter) => TextDirection.rtl,
      _ => TextDirection.ltr,
    },
    // But it starts where everything else does.
    textAlign: switch (Directionality.of(context)) {
      TextDirection.ltr => TextAlign.left,
      TextDirection.rtl => TextAlign.right,
    },
  );
}
