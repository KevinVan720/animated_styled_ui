import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../section.dart';
import 'demo.dart';

/// The tools for a text, with lines between them.
const _formats = [
  ('Bold', Icons.format_bold),
  ('Italic', Icons.format_italic),
  ('Underlined', Icons.format_underlined),
  null,
  ('List', Icons.format_list_bulleted),
  ('Quote', Icons.format_quote),
  ('Code', Icons.code),
  null,
  ('Large', Icons.format_size),
  ('Highlighted', Icons.border_color_outlined),
];

final actionDemos = [
  Demo(
    'Button',
    'Does something. The first one is what most people want, and it is busy '
        'for a moment then.',
    (context) => Items([
      Kept(
        false,
        builder: (isSaving, onChanged) => StyledButton(
          busy: isSaving,
          onPressed: () async {
            onChanged(true);
            await Future<void>.delayed(const Duration(seconds: 2));
            onChanged(false);
            if (context.mounted) say(context, 'It is saved.');
          },
          icon: const Icon(Icons.cloud_upload_outlined),
          child: const Text('Save'),
        ),
      ),
      StyledButton.secondary(
        onPressed: () => say(context, 'Nothing has changed.'),
        icon: const Icon(Icons.close),
        child: const Text('Cancel'),
      ),
      StyledButton.plain(
        onPressed: () => say(context, 'Maybe later.'),
        child: const Text('Skip'),
      ),
      StyledButton.destructive(
        onPressed: () => say(context, 'It is gone.'),
        child: const Text('Delete'),
      ),
      const StyledButton(onPressed: null, child: Text('Disabled')),
    ]),
  ),
  Demo(
    'Icon button',
    'Has only an icon. Its tooltip says what it does.',
    (context) => Items([
      StyledIconButton(
        icon: const Icon(Icons.search),
        semanticLabel: 'Search',
        onPressed: () => say(context, 'What are you looking for?'),
      ),
      Kept(
        true,
        builder: (isLiked, onChanged) => StyledIconButton(
          icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border),
          semanticLabel: 'Like',
          selected: isLiked,
          onPressed: () => onChanged(!isLiked),
        ),
      ),
    ]),
  ),
  Demo(
    'Floating button',
    'The most important action of a page, in front of it.',
    (context) => Items([
      StyledButton.floating(
        icon: const Icon(Icons.add),
        semanticLabel: 'New',
        onPressed: () => say(context, 'A new one.'),
      ),
      StyledButton.floating(
        icon: const Icon(Icons.edit_outlined),
        onPressed: () => say(context, 'Dear Ada,'),
        child: const Text('Write'),
      ),
    ]),
  ),
  Demo(
    'Split button',
    'What most people want, and a menu with other ways to do that.',
    (context) => StyledSplitButton(
      onPressed: () => say(context, 'It is on its way.'),
      items: [
        StyledMenuItem(
          label: 'Send tomorrow',
          icon: const Icon(Icons.schedule),
          onPressed: () => say(context, 'It goes out tomorrow.'),
        ),
        StyledMenuItem(
          label: 'Keep as a draft',
          icon: const Icon(Icons.drafts_outlined),
          onPressed: () => say(context, 'It is a draft.'),
        ),
      ],
      icon: const Icon(Icons.send),
      child: const Text('Send'),
    ),
  ),
  Demo(
    'Slide to confirm',
    'For what must never happen by accident, such as a payment.',
    (context) => _Again(
      builder: (key) => StyledSlideToConfirm(
        key: key,
        label: r'Slide to pay $48',
        workingLabel: 'Paying',
        doneLabel: r'Paid $48',
        onConfirm: () => Future<void>.delayed(const Duration(seconds: 1)),
      ),
    ),
  ),
  Demo(
    'Hold to confirm',
    'The same as a button, for somebody who really means it.',
    (context) => _Again(
      builder: (key) => StyledHoldToConfirm(
        key: key,
        label: 'Hold to delete',
        doneLabel: 'Deleted',
        icon: const Icon(Icons.delete_outline),
        isDestructiveAction: true,
        onConfirm: () => Future<void>.delayed(const Duration(seconds: 1)),
      ),
    ),
  ),
  Demo(
    'Toggle',
    'Turns one thing on or off.',
    (context) => Kept(
      true,
      builder: (isBold, onChanged) => StyledToggle(
        selected: isBold,
        onChanged: onChanged,
        child: const Text('Bold'),
      ),
    ),
  ),
  Demo(
    'Toggle group',
    'Turns any number of things on or off.',
    (context) => Kept(
      const {'sa', 'su'},
      builder: (days, onChanged) => StyledToggleGroup(
        options: const {'fr': Text('Fr'), 'sa': Text('Sa'), 'su': Text('Su')},
        values: days,
        onChanged: onChanged,
        semanticLabel: 'Days',
      ),
    ),
  ),
  Demo(
    'Button group',
    'A few buttons that belong together.',
    (context) => Kept(
      100,
      builder: (zoom, onChanged) => StyledButtonGroup(
        semanticLabel: 'Zoom',
        items: [
          StyledButtonGroupItem(
            icon: const Icon(Icons.remove),
            semanticLabel: 'Smaller',
            onPressed: zoom > 25 ? () => onChanged(zoom - 25) : null,
          ),
          StyledButtonGroupItem(
            label: '$zoom %',
            onPressed: () => onChanged(100),
          ),
          StyledButtonGroupItem(
            icon: const Icon(Icons.add),
            semanticLabel: 'Larger',
            onPressed: zoom < 200 ? () => onChanged(zoom + 25) : null,
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Toolbar',
    'The tools for one thing. The last ones are in a menu if there is too '
        'little space.',
    (context) => Kept(
      const {'Bold'},
      builder: (formats, onChanged) {
        void change(String name) => onChanged(
          formats.contains(name)
              ? formats.difference({name})
              : {...formats, name},
        );
        return StyledToolbar(
          semanticLabel: 'Format',
          overflowBuilder: (context, hidden) => StyledMenuButton.icon(
            semanticLabel: 'More',
            items: [
              for (final index in hidden)
                if (_formats[index] case (final name, final icon))
                  StyledMenuItem(
                    label: name,
                    icon: Icon(icon),
                    selected: formats.contains(name),
                    onPressed: () => change(name),
                  ),
            ],
          ),
          children: [
            for (final format in _formats)
              switch (format) {
                (final name, final icon) => StyledIconButton(
                  icon: Icon(icon),
                  semanticLabel: name,
                  selected: formats.contains(name),
                  onPressed: () => change(name),
                ),
                null => const StyledSeparator(direction: Axis.vertical),
              },
          ],
        );
      },
    ),
  ),
  Demo(
    'Link',
    'Opens something else, also from the middle of a text.',
    (context) => Text.rich(
      TextSpan(
        text: 'If you go on, you agree to our ',
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: StyledLink(
              onPressed: () => say(context, 'They are long.'),
              child: const Text('terms of use'),
            ),
          ),
          const TextSpan(text: '. They are the same for everybody.'),
        ],
      ),
    ),
  ),
  Demo(
    'Keyboard key',
    'Shows which keys do something.',
    (context) => const Items([
      StyledKbd('Esc'),
      StyledKbd.shortcut(SingleActivator(LogicalKeyboardKey.keyK, meta: true)),
    ]),
  ),
];

/// Something that somebody can only do once, and a button that starts again.
class _Again extends StatelessWidget {
  const _Again({required this.builder});

  final Widget Function(Key key) builder;

  @override
  Widget build(BuildContext context) => Kept(
    0,
    builder: (times, onChanged) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        builder(ValueKey(times)),
        StyledButton.plain(
          onPressed: () => onChanged(times + 1),
          child: const Text('Start again'),
        ),
      ],
    ),
  );
}
