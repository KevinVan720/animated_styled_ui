part of '../stint_styled.dart';

/// What the pages of Stint are made of. The pages themselves are the same in all
/// its editions. This one has the components of `animated_styled_ui`, so every
/// part of a page moves when the look changes.
class _StyledKit extends StudioKit {
  const _StyledKit();

  // The space around things.

  @override
  double get gutter => 28;

  @override
  double get columnGap => 8;

  /// All words begin where the titles and the cards do.
  @override
  double get bare => 0;

  @override
  double get faceOverMarks => 28;

  @override
  double get signInset => (_SignButton.smallSize - _SignButton.smallSign) / 2;

  @override
  EdgeInsets margins(BuildContext context) =>
      const EdgeInsets.symmetric(horizontal: _margin);

  /// The button at the end of the bar turns into the menu with all of it.
  @override
  bool get newBesideBar => true;

  // Texts and signs.

  @override
  StudioText text(BuildContext context) {
    // They belong to the texts around them, so they move with those to another
    // look.
    final here = DefaultTextStyle.of(context).style;
    final ink = here.color!, faint = ink.withValues(alpha: 0.7);
    final theme = StyledTheme.of(context), isDark = context.isDark;
    TextStyle of(
      double size, {
      FontWeight weight = FontWeight.w400,
      Color? color,
      double? height,
    }) => here.copyWith(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
    final good =
        theme.successColor ??
        (isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D));
    return StudioText(
      title: of(18, weight: FontWeight.w600).merge(theme.titles?.textStyle),
      name: of(15, weight: FontWeight.w600),
      row: of(15, weight: FontWeight.w500),
      body: of(15, height: 1.45),
      reading: of(14, height: 1.5),
      quiet: of(13, color: faint),
      small: of(12.5, color: faint).merge(_digits),
      heading: of(14, weight: FontWeight.w600),
      faint: faint,
      good: good,
      goodGround: good.withValues(alpha: 0.14),
      bad:
          theme.errorColor ??
          (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626)),
    );
  }

  @override
  Widget sign(StudioSign sign, {double? size, Color? color}) =>
      Icon(_signs[sign], size: size, color: color);

  @override
  Widget signMark(BuildContext context, StudioSign sign, {String? who}) {
    final ink = who == null
        ? DefaultTextStyle.of(context).style.color!
        : context.inkOf(who);
    final (ground, onGround) = context.tintOf(ink);
    return _Tile(
      size: 36,
      color: ground,
      ink: onGround,
      child: this.sign(sign),
    );
  }

  // Who and what.

  @override
  Widget face(BuildContext context, String who, {double size = 36}) =>
      _Face(who, size: size);

  @override
  Widget projectMark(
    BuildContext context,
    String project, {
    bool small = false,
  }) => _ProjectMark(project, size: small ? 28 : 36);

  @override
  Color? nameColor(BuildContext context, String who) => null;

  @override
  Widget dot(BuildContext context, String who) => StyledContainer(
    startsHidden: false,
    style: Style(
      width: 10,
      height: 10,
      color: context.inkOf(who),
      shape: context.tileOf(10),
    ),
  );

  @override
  Widget state(RawWorkState state, {double? size, String? label}) =>
      StyledWorkMark(
        state: state,
        semanticLabel: label,
        style: size == null ? null : Style(width: size, height: size),
      );

  @override
  Widget badge(int count, String label) =>
      StyledBadge(count: count, tone: StyledTone.accent, semanticLabel: label);

  @override
  Widget count(BuildContext context, int value) => DefaultTextStyle.merge(
    style: text(context).small,
    child: StyledCounter(value, format: (n) => context.words.number(n.round())),
  );

  // Pages.

  @override
  Widget page(
    BuildContext context, {
    required String title,
    VoidCallback? back,
    List<Widget> acts = const [],
    bool whole = false,
    bool scroll = true,
    Widget? footer,
    required Widget body,
  }) => RawRoutePresentationScope(
    presentation: back == null
        ? RawRoutePresentation.root
        : RawRoutePresentation.pushed,
    child: _Page(
      title: title,
      onBack: back,
      actions: acts,
      isWhole: whole,
      scrolls: scroll,
      isFilled: body is _TalkFrame,
      footer: footer,
      body: body,
    ),
  );

  @override
  bool get talkBarRunsOn => true;

  @override
  Widget talkPage(
    BuildContext context, {
    required Widget mark,
    required String title,
    required List<String> facts,
    required StudioViews views,
    Widget? act,
    VoidCallback? back,
    required bool scroll,
    required Widget body,
  }) => RawRoutePresentationScope(
    presentation: back == null
        ? RawRoutePresentation.root
        : RawRoutePresentation.pushed,
    child: _Page(
      title: title,
      mark: mark,
      facts: context.isPhone ? facts.lastOrNull : facts.join(context.words.dot),
      onBack: back,
      actions: [?act],
      tabs: _Views(views),
      isWhole: !scroll,
      scrolls: scroll,
      isFilled: true,
      body: body,
    ),
  );

  /// A talk goes on to the edges of its page, but what is beside it doesn't.
  @override
  Widget sided(
    BuildContext context, {
    required Widget Function(Widget body) page,
    required Widget Function(Widget body, Widget side) together,
    required Widget body,
    required Widget? side,
  }) => page(
    side == null
        ? body
        : body is TalkView
        ? Padding(
            padding: const EdgeInsetsDirectional.only(end: _margin),
            child: together(body, side),
          )
        : together(body, side),
  );

  @override
  Route<void> route(WidgetBuilder builder) =>
      StyledPageRoute<void>(morphs: true, builder: builder);

  @override
  Widget views(BuildContext context, StudioViews views, {bool wide = false}) =>
      _Views(views);

  // Boxes and lists.

  @override
  Widget card(
    BuildContext context,
    StudioCard kind,
    Widget child, {
    String? project,
  }) => switch (kind) {
    StudioCard.picked => _Card(
      vertical: 10,
      side: BorderSide(
        color: StyledTheme.of(context).accentColor ?? context.inkAt(0),
        width: 1.5,
      ),
      child: child,
    ),
    _ => _Card(child: child),
  };

  @override
  Widget section(
    BuildContext context, {
    required String title,
    Widget? trailing,
    required Widget child,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      StyledSectionHeader(title: title, trailing: trailing),
      switch (child) {
        // They have a box of their own.
        StyledTable() || _Folds() => child,
        StyledAnimatedRows() => StyledListSection(children: [child]),
        Lines(:final lines) when lines.every((line) => line is StintRow) =>
          StyledListSection(children: lines),
        _ => _Card(vertical: 12, child: child),
      },
    ],
  );

  @override
  Widget list(
    BuildContext context, {
    String? title,
    String? aside,
    required List<Widget> rows,
  }) {
    final list = StyledListSection(children: rows);
    if (title == null) return list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StyledSectionHeader(
          title: title,
          trailing: switch (aside) {
            final aside? => Text(aside, style: text(context).quiet),
            null => null,
          },
        ),
        list,
      ],
    );
  }

  @override
  Widget row(
    BuildContext context, {
    Key? key,
    Widget? leading,
    required String title,
    int titleLines = 2,
    String? facts,
    int? factLines,
    Widget? trailing,
    Widget? act,
    bool selected = false,
    bool opensHere = false,
    VoidCallback? onPressed,
    VoidCallback? onHold,
  }) {
    final end = [?trailing, if (act != null) StintRowKey(child: act)];
    return StintRow(
      key: key,
      row: StintWholeRow(
        child: StyledListTile(
          leading: onHold == null
              ? leading
              : Semantics(onLongPress: onHold, child: leading),
          title: Text(
            title,
            maxLines: titleLines,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: facts == null
              ? null
              : Text(
                  facts,
                  maxLines: factLines ?? 3,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: switch (end) {
            [] => null,
            [final one] => one,
            _ => Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: end),
          },
          selected: selected ? true : null,
          onPressed: onPressed,
        ),
      ),
    );
  }

  @override
  Widget line(BuildContext context) => const StyledSeparator();

  @override
  Widget well(
    BuildContext context,
    Widget child, {
    required EdgeInsets padding,
  }) => StyledContainer(
    startsHidden: false,
    style: Style(
      width: double.infinity,
      padding: padding,
      color: DefaultTextStyle.of(context).style.color!.withValues(alpha: 0.06),
      shape: context.tileOf(32),
    ),
    child: child,
  );

  @override
  Widget terms(
    BuildContext context,
    List<(String, String, VoidCallback?)> terms,
  ) => StyledDescriptionList(
    items: [
      for (final (term, value, onPressed) in terms)
        StyledDescription(
          term: term,
          description: onPressed == null
              ? Text(value)
              : StyledLink(onPressed: onPressed, child: Text(value)),
        ),
    ],
  );

  @override
  Widget folds(
    BuildContext context,
    List<({String title, String facts, Widget child})> folds,
  ) => _Folds(
    child: StyledAccordion(
      children: [
        for (final (index, (:title, :facts, :child)) in folds.indexed)
          StyledDisclosure(
            value: index,
            title: '$title${context.words.dot}$facts',
            child: child,
          ),
      ],
    ),
  );

  @override
  Widget empty(
    BuildContext context, {
    required String title,
    String? body,
    String? act,
    StudioSign? sign,
    VoidCallback? onAct,
  }) => StyledEmptyState(
    icon: Icon(sign == null ? LucideIcons.inbox : _signs[sign]),
    title: title,
    message: body,
    actions: [if (act != null) button(context, act, onAct)],
  );

  @override
  Widget loading(BuildContext context, String label) => Semantics(
    container: true,
    label: label,
    liveRegion: true,
    child: const StyledSkeleton(lines: 6),
  );

  @override
  Widget failed(
    BuildContext context, {
    required String title,
    required String help,
    required VoidCallback onRetry,
  }) => StyledStatusView.error(title: title, message: help, onRetry: onRetry);

  // Buttons.

  @override
  Widget button(
    BuildContext context,
    String label,
    VoidCallback? onPressed, {
    StudioAct act = StudioAct.plain,
    Widget? sign,
    bool small = false,
    bool wide = false,
  }) {
    // One in a line of words has their size. All others have the same height.
    final style = small && act == StudioAct.quiet
        ? const Style(
            minHeight: 32,
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            textStyle: TextStyle(fontSize: 13),
          )
        : Style(width: wide ? double.infinity : null);
    final icon = sign == null ? null : ExcludeSemantics(child: sign);
    final child = Text(label);
    return switch (act) {
      StudioAct.main => StyledButton(
        onPressed: onPressed,
        style: style,
        icon: icon,
        child: child,
      ),
      StudioAct.plain => StyledButton.secondary(
        onPressed: onPressed,
        style: style,
        icon: icon,
        child: child,
      ),
      StudioAct.quiet => StyledButton.plain(
        onPressed: onPressed,
        style: style,
        icon: icon,
        child: child,
      ),
      StudioAct.danger => StyledButton.destructive(
        onPressed: onPressed,
        style: style,
        icon: icon,
        child: child,
      ),
    };
  }

  @override
  Widget signButton(
    BuildContext context,
    StudioSign sign,
    String label,
    VoidCallback? onPressed, {
    String? hint,
    bool small = false,
    (int, String)? badge,
  }) {
    final button = _SignButton(
      _signs[sign]!,
      label: label,
      hint: hint,
      onPressed: onPressed,
      isSmall: small,
    );
    return switch (badge) {
      (final count, final label) when count > 0 => StyledBadge(
        count: count,
        tone: StyledTone.accent,
        semanticLabel: label,
        child: button,
      ),
      _ => button,
    };
  }

  @override
  Widget ways(
    BuildContext context, {
    required (String, VoidCallback) other,
    required (String, VoidCallback) main,
  }) {
    final isPhone = context.isPhone;
    final no = button(context, other.$1, other.$2, wide: isPhone);
    final yes = button(
      context,
      main.$1,
      main.$2,
      act: StudioAct.main,
      wide: isPhone,
    );
    return isPhone
        ? StintPair(first: no, second: yes)
        : Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [no, yes],
          );
  }

  @override
  Widget unfolds(
    BuildContext context,
    String label, {
    required bool open,
    required VoidCallback onPressed,
  }) {
    final isToRight = Directionality.of(context) == TextDirection.ltr;
    return MergeSemantics(
      child: Semantics(
        expanded: open,
        child: StyledButton.plain(
          onPressed: onPressed,
          style: Style(
            minHeight: 28,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            // Its words begin where those above it do.
            offset: Offset(isToRight ? -8 : 8, 0),
            textStyle: text(context).quiet,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Flexible(child: Text(label)),
              StyledContainer(
                startsHidden: false,
                style: Style(
                  turns: !open
                      ? 0
                      : isToRight
                      ? 0.25
                      : -0.25,
                ),
                child: const Icon(LucideIcons.chevronRightDir, size: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget press(
    BuildContext context, {
    required String label,
    required VoidCallback onPressed,
    required Widget child,
  }) => StyledButton.plain(
    onPressed: onPressed,
    semanticLabel: label,
    style: const Style(minWidth: 0, minHeight: 0, padding: EdgeInsets.zero),
    child: child,
  );

  // Choices.

  @override
  Widget pick<T>(
    BuildContext context, {
    required String label,
    required T value,
    required List<(T, String)> options,
    required ValueChanged<T> onChanged,
  }) {
    final name = options.firstWhere((option) => option.$1 == value).$2;
    return StyledMenuButton.secondary(
      semanticLabel: '$label: $name',
      // Some looks have higher buttons, which would touch the lines between two
      // rows.
      style: const Style(minHeight: 40),
      placement: const RawPopoverPlacement(align: RawPopoverAlign.end),
      items: [
        for (final (option, name) in options)
          StyledMenuItem(
            label: name,
            selected: option == value,
            onPressed: () => onChanged(option),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Flexible(child: PickName(name)),
          const Icon(LucideIcons.chevronDown, size: 16),
        ],
      ),
    );
  }

  @override
  Widget choice<T extends Object>(
    BuildContext context, {
    required String label,
    required T? value,
    required List<(T, String)> options,
    bool wide = false,
    bool clears = false,
    required ValueChanged<T?> onChanged,
  }) {
    final names = {for (final (value, name) in options) value: Text(name)};
    return clears
        ? StyledToggleGroup<T>(
            semanticLabel: label,
            multiple: false,
            // The names of the photos beside them have this size, too.
            toggleStyle: const Style(textStyle: TextStyle(fontSize: 14)),
            options: names,
            values: {?value},
            onChanged: (values) => onChanged(values.firstOrNull),
          )
        : StyledSegmentedButton<T>(
            semanticLabel: label,
            style: wide ? const Style(width: double.infinity) : null,
            options: names,
            value: value,
            onChanged: onChanged,
          );
  }

  @override
  Widget toggle(
    BuildContext context, {
    required String label,
    String? note,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      spacing: 16,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              ExcludeSemantics(child: Text(label, style: text(context).row)),
              if (note != null) Text(note, style: text(context).quiet),
            ],
          ),
        ),
        StyledSwitch(semanticLabel: label, value: value, onChanged: onChanged),
      ],
    ),
  );

  @override
  Widget slider(
    BuildContext context, {
    required String label,
    required double value,
    required double min,
    required double max,
    required String Function(double value) say,
    required ValueChanged<double> onChanged,
  }) => StyledSlider(
    semanticLabel: label,
    semanticFormatterCallback: say,
    value: value,
    min: min,
    max: max,
    onChanged: onChanged,
  );

  @override
  Widget chip(
    BuildContext context,
    String label, {
    bool? on,
    VoidCallback? onPressed,
    (String, VoidCallback)? remove,
  }) => remove == null
      ? StyledChip(
          label: label,
          selected: on ?? false,
          onSelected: onPressed == null ? null : (_) => onPressed(),
        )
      : StyledChip(
          label: label,
          semanticLabel: remove.$1,
          selected: true,
          icon: const Icon(LucideIcons.x, size: 14),
          onSelected: (_) => remove.$2(),
        );

  // Fields.

  @override
  Widget write(
    BuildContext context, {
    required String label,
    String? hint,
    String? error,
    String? unit,
    TextEditingController? controller,
    String? value,
    int lines = 1,
    int? most,
    bool wraps = false,
    bool autofocus = false,
    required ValueChanged<String> onChanged,
  }) => StyledTextField(
    labelText: label,
    hintText: hint,
    errorText: error,
    controller: controller,
    initialValue: value,
    suffixText: unit,
    minLines: lines > 1
        ? lines
        : wraps
        ? 1
        : null,
    maxLines: lines > 1
        ? most ?? 8
        : wraps
        ? 3
        : 1,
    keyboardType: unit == null ? null : TextInputType.number,
    textInputAction: wraps ? TextInputAction.done : null,
    inputFormatters: wraps
        ? [FilteringTextInputFormatter.singleLineFormatter]
        : null,
    autofocus: autofocus,
    onChanged: onChanged,
  );

  @override
  Widget choose<T extends Object>(
    BuildContext context, {
    required String label,
    String? hint,
    String? error,
    required T? value,
    required List<(T, String)> options,
    bool open = false,
    bool type = false,
    required ValueChanged<T> onChanged,
  }) {
    final names = {for (final (value, name) in options) value: name};
    if (open) {
      return StyledRadioGroup<T>(
        labelText: label,
        errorText: error,
        options: names,
        value: value,
        onChanged: onChanged,
      );
    }
    if (type) {
      return StyledCombobox<T>(
        labelText: label,
        hintText: hint,
        errorText: error,
        options: names,
        value: value,
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
      );
    }
    return StyledSelect<T>(
      labelText: label,
      hintText: hint,
      errorText: error,
      options: names,
      value: value,
      onChanged: onChanged,
    );
  }

  @override
  Widget chooseSeveral<T extends Object>(
    BuildContext context, {
    required String label,
    String? hint,
    String? error,
    required List<T> values,
    required List<(T, String)> options,
    bool open = false,
    required ValueChanged<List<T>> onChanged,
  }) {
    final names = {for (final (value, name) in options) value: name};
    return open
        ? StyledCheckboxGroup<T>(
            labelText: label,
            errorText: error,
            options: names,
            values: {...values},
            onChanged: (values) => onChanged([...values]),
          )
        : StyledMultiSelect<T>(
            labelText: label,
            hintText: hint,
            errorText: error,
            options: names,
            values: {...values},
            onChanged: (values) => onChanged([...values]),
          );
  }

  @override
  Widget date(
    BuildContext context, {
    required String label,
    required DateTime value,
    required ValueChanged<DateTime> onChanged,
  }) => StyledDatePicker(
    labelText: label,
    value: value,
    firstDate: DateTime(2020),
    lastDate: DateTime(2040, 12, 31),
    currentDate: studyToday,
    onChanged: (date) {
      if (date != null) onChanged(date);
    },
  );

  @override
  Widget dates(
    BuildContext context, {
    required String label,
    required RawDateRange value,
    required DateTime first,
    required DateTime last,
    required ValueChanged<RawDateRange> onChanged,
  }) => StyledDateRangePicker(
    labelText: label,
    values: value,
    firstDate: first,
    lastDate: last,
    currentDate: studyToday,
    onChanged: (values) {
      if (values != null) onChanged(values);
    },
  );

  @override
  Widget time(
    BuildContext context, {
    required String label,
    required int minute,
    required ValueChanged<int> onChanged,
  }) => StyledTimePicker(
    labelText: label,
    value: RawTimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    onChanged: (time) {
      if (time != null) onChanged(time.hour * 60 + time.minute);
    },
  );

  /// Two times are short, so they are beside each other if they fit there.
  @override
  Widget fields(BuildContext context, List<Widget> fields) => switch (fields) {
    [final StyledTimePicker from, final StyledTimePicker to] => StintPair(
      first: from,
      second: to,
      spacing: 12,
      runSpacing: between(14),
    ),
    _ => StyledAnimatedRows(
      items: [...fields.indexed],
      keyOf: (item) => item.$1,
      spacing: between(14),
      itemBuilder: (context, item) => item.$2,
    ),
  };

  @override
  Widget labelled(
    BuildContext context,
    String label,
    Widget child, {
    bool parts = false,
  }) => StyledField(labelText: label, child: child);

  @override
  Widget search(
    BuildContext context, {
    required String label,
    required String hint,
    required String clear,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
  }) => StyledSearchField(
    semanticLabel: label,
    hintText: hint,
    controller: controller,
    onChanged: onChanged,
  );

  @override
  Widget panel(
    BuildContext context, {
    required String label,
    required String button,
    required StudioSign sign,
    required WidgetBuilder builder,
  }) => StyledPopover.secondary(
    semanticLabel: button,
    placement: const RawPopoverPlacement(gap: 6, align: RawPopoverAlign.end),
    popoverStyle: const Style(width: 440, padding: EdgeInsets.all(20)),
    builder: (context, close) => builder(context),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [this.sign(sign, size: 18), Text(button)],
    ),
  );

  // Talks.

  @override
  double get talkWidth => 760;

  @override
  Widget talkFrame(
    BuildContext context, {
    required bool beside,
    required Widget talk,
    required Widget field,
  }) => _TalkFrame(talk: talk, field: field, isBeside: beside);

  @override
  EdgeInsets talkPadding(BuildContext context, {required bool beside}) =>
      EdgeInsetsDirectional.fromSTEB(
        _margin,
        16,
        _TalkFrame.endOf(isBeside: beside),
        20,
      ).resolve(Directionality.of(context));

  @override
  Widget formOverField(
    BuildContext context, {
    required Widget form,
    required Widget field,
  }) => _TalkFrame(
    talk: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(_margin, 20, _margin, 20),
      child: form,
    ),
    field: field,
  );

  @override
  Widget follow(
    BuildContext context, {
    required ScrollController controller,
    required int newCount,
    required ValueChanged<bool> onFollowing,
    required Widget child,
  }) => StyledFollowEnd(
    controller: controller,
    newCount: newCount,
    onFollowingChanged: onFollowing,
    child: child,
  );

  @override
  Widget field(
    BuildContext context, {
    required TextEditingController controller,
    FocusNode? focusNode,
    required String hint,
    List<RawMentionTrigger> triggers = const [],
    required ValueChanged<String> onSend,
    VoidCallback? onVoice,
  }) => _Composer(
    controller: controller,
    focusNode: focusNode,
    hint: hint,
    triggers: triggers,
    onSend: onSend,
    onVoice: onVoice,
  );

  @override
  Widget speaking(
    BuildContext context, {
    required double level,
    required String length,
    required VoidCallback onCancel,
    required VoidCallback onSend,
  }) => _Recording(
    level: level,
    length: length,
    onCancel: onCancel,
    onSend: onSend,
  );

  @override
  Widget voice(
    BuildContext context, {
    required List<double> levels,
    required Duration position,
    required Duration length,
    required bool playing,
    required VoidCallback onPlay,
    required ValueChanged<Duration> onSeek,
  }) => _Voice(
    levels: levels,
    position: position,
    length: length,
    isPlaying: playing,
    onPlay: onPlay,
    onSeek: onSeek,
  );

  @override
  Widget bubble(
    BuildContext context,
    String text, {
    required bool own,
    required RawChatRunPosition position,
    String? sender,
    DateTime? time,
    RawChatStatus? status,
  }) => StyledMessageBubble(
    text: text,
    outgoing: own,
    position: position,
    sender: sender,
    time: time,
    status: status,
  );

  @override
  Widget arriving(
    InlineSpan span, {
    required bool isNew,
    required TextStyle style,
  }) => StyledArrivingText.rich(
    span,
    done: true,
    isNew: isNew,
    style: Style(textStyle: style),
  );

  @override
  Widget appear({required bool isNew, required Widget child}) =>
      StyledContainer(
        startsHidden: isNew,
        style: const Style(hidden: Style(opacity: 0, offset: Offset(0, 12))),
        child: child,
      );

  @override
  Widget change(BuildContext context, List<RawCodeLine> lines) =>
      StyledCodeBlock.lines(
        lines,
        wrap: true,
        textDirection: Directionality.of(context),
        copyable: false,
        style: Style(textStyle: text(context).reading),
      );

  // Hours.

  @override
  Widget hours(
    BuildContext context, {
    required String label,
    required String Function(int minutes) say,
    required List<StudioShare> shares,
    (int, String)? left,
    bool legend = false,
  }) => StyledMeter.parts(
    [
      for (final (index, share) in shares.indexed)
        RawMeterPart(
          share.name,
          share.minutes.toDouble(),
          color: switch (share) {
            StudioShare(:final who?) => context.inkOf(who),
            StudioShare(:final project?) => _ProjectMark.signOf(
              context,
              project,
            ).$2,
            _ => context.inkAt(index),
          },
        ),
    ],
    total: switch (left) {
      (final minutes, _) => shares.fold<double>(
        minutes.toDouble(),
        (sum, share) => sum + share.minutes,
      ),
      null => null,
    },
    freeLabel: left?.$2,
    legend: legend,
    // The page says it above the bar.
    valueText: '',
    semanticLabel: label,
    valueFormat: RawChartValueFormat.custom(
      (minutes, _, _) => say(minutes.round()),
    ),
  );

  @override
  Widget figures(BuildContext context, List<StudioFigure> figures) {
    final words = context.words;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        for (final figure in figures)
          Expanded(
            child: StyledStat(
              labelText: figure.label,
              valueText: figure.value ?? words.duration(figure.minutes!),
              change: figure.change == 0 ? null : figure.change,
              changeText: figure.change == 0
                  ? null
                  : words.duration(figure.change.abs()),
              detailText: figure.change == 0 ? figure.note : figure.beside,
            ),
          ),
      ],
    );
  }

  @override
  Widget hoursTable(
    BuildContext context, {
    required String label,
    required List<String> projects,
    required List<(String, List<int>)> rows,
  }) {
    final controller = context.crew.c, words = controller.words;
    final strong = text(context).heading;
    int sum(Iterable<int> minutes) => minutes.fold(0, (a, b) => a + b);
    Widget figure(int minutes, {bool isStrong = false}) => Text(
      minutes == 0 ? '–' : words.duration(minutes),
      style: isStrong ? strong.merge(_digits) : _digits,
    );
    return StyledTable(
      semanticLabel: label,
      columns: [
        StyledTableColumn(label: words.name, flex: 2),
        for (final project in projects)
          StyledTableColumn(
            label: controller.projectName(project),
            isNumeric: true,
          ),
        StyledTableColumn(label: words.total, isNumeric: true),
      ],
      rows: [
        for (final (who, minutes) in rows)
          [
            Text(controller.personName(who), style: strong),
            for (final minutes in minutes) figure(minutes),
            figure(sum(minutes), isStrong: true),
          ],
        [
          Text(words.everybody, style: strong),
          for (final (index, _) in projects.indexed)
            figure(sum([for (final (_, m) in rows) m[index]]), isStrong: true),
          figure(sum([for (final (_, m) in rows) sum(m)]), isStrong: true),
        ],
      ],
    );
  }

  @override
  Widget days(
    BuildContext context, {
    required String label,
    required List<String> names,
    required List<int> minutes,
    required int today,
  }) => _DayBars(label: label, names: names, minutes: minutes, chosen: today);

  @override
  Widget steps(
    BuildContext context, {
    required List<String> names,
    required int now,
  }) => StyledStepProgress(
    steps: [for (final name in names) StyledStep(label: name)],
    currentStep: now,
  );

  // Pictures, files and tasks.

  @override
  Widget picture(BuildContext context, List<RawViewerImage> pictures, int i) =>
      StyledThumbnail(images: pictures, index: i);

  @override
  void showPictures(
    BuildContext context,
    List<RawViewerImage> pictures,
    int first,
  ) => showStyledImageViewer(
    context: context,
    images: pictures,
    initialIndex: first,
  );

  @override
  Widget slide(
    BuildContext context, {
    required String label,
    required String working,
    required String done,
    required StudioSign sign,
    required Future<void> Function() onConfirm,
  }) => StyledSlideToConfirm(
    label: label,
    workingLabel: working,
    doneLabel: done,
    icon: this.sign(sign),
    onConfirm: onConfirm,
  );

  @override
  Widget upload(
    BuildContext context, {
    required String label,
    required String hint,
    required bool takesDrops,
    required bool over,
    required VoidCallback onPressed,
  }) => StyledFileUpload(
    buttonLabel: label,
    hintText: takesDrops ? context.words.dropFiles : hint,
    isDragging: over,
    onPressed: onPressed,
  );

  @override
  Widget fileMark(BuildContext context, Attachment file) => _FileMark(file);

  @override
  Widget files(
    BuildContext context,
    List<ProjectFile> files, {
    required ProjectFile chosen,
    required ValueChanged<ProjectFile> onChosen,
  }) => _FileTree(files, chosen: chosen, onChosen: onChosen);

  @override
  void showFiles(
    BuildContext context,
    List<Attachment> files,
    int first, {
    required ValueChanged<Attachment> onRemove,
  }) => _openSheet<void>(
    context,
    title: context.words.attachments,
    width: viewerWidth(context, chrome: 360, inset: 96, widest: 720),
    builder: (context) =>
        _FileViewer(files: files, first: first, onRemoved: onRemove),
  );

  @override
  Widget board(
    BuildContext context, {
    required String label,
    required List<RawBoardColumn<Task>> columns,
    required bool Function(RawBoardMove<Task> move) canMove,
    required ValueChanged<RawBoardMove<Task>> onMove,
    required ValueChanged<Task> onOpen,
    required Widget Function(Task task) card,
  }) => LayoutBuilder(
    builder: (context, constraints) => StyledBoard<Task>(
      semanticLabel: label,
      columns: columns,
      columnWidth: max(256, ((constraints.maxWidth - 36) / 4).floorToDouble()),
      keyOf: (task) => task.id,
      labelOf: (task) => context.words.text(task.title),
      canMove: canMove,
      onMove: onMove,
      onActivate: onOpen,
      itemBuilder: (context, task) => card(task),
    ),
  );

  @override
  Widget lifted(BuildContext context, Widget child) => StyledCard(
    style: const Style(
      padding: EdgeInsets.all(12),
      turns: 0.004,
      shadows: [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );

  @override
  Widget dropPlace(
    BuildContext context,
    String label, {
    required bool over,
    required bool shut,
  }) {
    final theme = StyledTheme.of(context);
    final accent = theme.accentColor ?? context.inkAt(0);
    final ink = DefaultTextStyle.of(context).style.color!;
    return StyledContainer(
      startsHidden: false,
      style: Style(
        childAlignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        color: over ? accent : context.surface,
        shape: context.tileOf(over ? 44 : 28),
        side: BorderSide(color: ink.withValues(alpha: 0.2)),
        opacity: shut ? 0.5 : 1,
        textStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: over
              ? accent.computeLuminance() > 0.4
                    ? const Color(0xFF000000)
                    : const Color(0xFFFFFFFF)
              : ink,
        ),
      ),
      child: Text(label, maxLines: 1, softWrap: false),
    );
  }

  @override
  Widget swipe(
    BuildContext context, {
    Key? key,
    required String label,
    required VoidCallback onDelete,
    required Widget child,
  }) => StyledSwipeActions(
    key: key,
    endActions: [
      StyledSwipeAction(
        label: label,
        icon: sign(StudioSign.delete),
        isDestructiveAction: true,
        onPressed: onDelete,
      ),
    ],
    child: child,
  );

  // Things that change.

  @override
  Widget swap<T>(T value, RawSwapBuilder<T> builder) => StyledSwap<T>(
    value: value,
    alignment: AlignmentDirectional.topStart,
    builder: builder,
  );

  @override
  Widget rows<T>(
    List<T> items, {
    required Object? Function(T item) keyOf,
    required RawAnimatedRowBuilder<T> builder,
  }) => StyledAnimatedRows<T>(items: items, keyOf: keyOf, itemBuilder: builder);

  // What opens over a page.

  @override
  void notice(
    BuildContext context,
    String text, {
    (String, VoidCallback)? act,
  }) => showStyledToast(
    context: context,
    message: text,
    actionLabel: act?.$1,
    onAction: act?.$2,
  );

  @override
  Future<T?> menu<T>(
    BuildContext anchor, {
    required String label,
    required List<StudioChoice<T>> choices,
  }) async {
    T? chosen;
    await openAt(
      anchor,
      label: label,
      menu: (context, builder) => StyledMenuButton.custom(
        semanticLabel: label,
        placement: RawPopoverPlacement(
          align: standsAtEnd(anchor)
              ? RawPopoverAlign.end
              : RawPopoverAlign.start,
        ),
        items: [
          for (final choice in choices)
            StyledMenuItem(
              label: choice.label,
              icon: switch (choice.leading) {
                final leading? => ExcludeSemantics(child: leading),
                null => null,
              },
              selected: choice.chosen,
              isDestructiveAction: choice.danger,
              onPressed: () => chosen = choice.value,
            ),
        ],
        // The button that was pressed is still there, below this one.
        buttonBuilder: (context, toggle, isOpen) => builder(
          context,
          RawOverlayAnchor(
            controller: MenuController(),
            isOpen: isOpen,
            open: toggle!,
            close: toggle,
            toggle: toggle,
          ),
        ),
      ),
    );
    return chosen;
  }

  @override
  Future<T?> sheet<T>(
    BuildContext context, {
    required String title,
    required List<Widget> Function(BuildContext context) builder,
  }) => _openSheet<T>(
    context,
    title: title,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: builder(context),
    ),
  );

  @override
  Future<T?> ask<T>(
    BuildContext context, {
    required String title,
    String? message,
    required List<(T?, String, StudioAct)> answers,
  }) => showStyledAlert<T>(
    context: context,
    morphs: true,
    title: title,
    message: message,
    actions: [
      for (final (value, label, act) in answers.reversed)
        StyledAlertAction(
          label: label,
          value: value,
          isDestructiveAction: act == StudioAct.danger,
        ),
    ],
  );
}
