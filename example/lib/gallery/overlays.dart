import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../landscapes.dart';
import '../section.dart';
import 'demo.dart';

const _photos = [
  RawViewerImage(Landscape(farm), title: 'The farm', caption: 'Friday'),
  RawViewerImage(Landscape(dunes), title: 'Dunes', caption: 'Saturday'),
  RawViewerImage(
    Landscape(lights),
    title: 'Northern lights',
    caption: 'Sunday',
  ),
];

final overlayDemos = [
  Demo(
    'Menu button',
    'Everything that somebody can do with one thing.',
    (context) => Items([
      Kept(
        'Name',
        builder: (sorting, onChanged) => StyledMenuButton(
          items: [
            for (final other in ['Name', 'Date', 'Size'])
              StyledMenuItem(
                label: other,
                selected: other == sorting,
                onPressed: () => onChanged(other),
              ),
            StyledMenuItem(
              label: 'Delete all',
              icon: const Icon(Icons.delete_outline),
              startsGroup: true,
              isDestructiveAction: true,
              onPressed: () => say(context, 'All of them are gone.'),
            ),
          ],
          child: Text('By ${sorting.toLowerCase()}'),
        ),
      ),
      StyledMenuButton.icon(
        semanticLabel: 'More',
        items: [
          StyledMenuItem(
            label: 'Share',
            onPressed: () => say(context, 'With whom?'),
          ),
        ],
      ),
    ]),
  ),
  Demo(
    'Context menu',
    'A menu for a right click or a long press on something.',
    (context) => StyledContextMenu(
      mergeSemantics: true,
      items: [
        StyledMenuItem(
          label: 'Rename',
          onPressed: () => say(context, 'What should it be called?'),
        ),
        StyledMenuItem(
          label: 'Delete',
          startsGroup: true,
          isDestructiveAction: true,
          onPressed: () => say(context, 'The photo is gone.'),
        ),
      ],
      child: StyledButton.secondary(
        onPressed: () => say(context, 'Hold it to see the menu.'),
        icon: const Icon(Icons.photo_outlined),
        child: const Text('Lake.jpg'),
      ),
    ),
  ),
  Demo(
    'Popover',
    'Anything beside the button that opens it.',
    (context) => StyledPopover.secondary(
      popoverStyle: const Style(width: 260),
      builder: (context, close) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          const Text('Anything can be in here, such as a button.'),
          StyledButton(onPressed: close, child: const Text('Done')),
        ],
      ),
      child: const Text('Open'),
    ),
  ),
  Demo(
    'Button that becomes a popup',
    'It grows into its menu, or into anything else, and back again.',
    (context) => Items([
      StyledMenuButton.floating(
        icon: const Icon(Icons.add),
        semanticLabel: 'New',
        items: [
          for (final (icon, label) in const [
            (Icons.edit_outlined, 'Note'),
            (Icons.photo_camera_outlined, 'Photo'),
            (Icons.mic_none, 'Recording'),
          ])
            StyledMenuItem(
              label: label,
              icon: Icon(icon),
              onPressed: () => say(context, 'A new ${label.toLowerCase()}.'),
            ),
        ],
      ),
      StyledPopover.floating(
        icon: const Icon(Icons.star_outline),
        semanticLabel: 'Rate',
        popoverStyle: const Style(width: 230),
        builder: (context, close) => Kept(
          0.0,
          builder: (stars, onChanged) => Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              const Text('How do you like it?'),
              StyledRating(value: stars, onChanged: onChanged),
              StyledButton(
                onPressed: stars == 0 ? null : close,
                child: const Text('Send'),
              ),
            ],
          ),
        ),
      ),
      StyledMenuButton.secondary(
        morphs: true,
        items: [
          for (final language in ['English', 'Deutsch', 'Italiano'])
            StyledMenuItem(
              label: language,
              onPressed: () => say(context, language),
            ),
        ],
        child: const Text('Language'),
      ),
    ]),
  ),
  Demo(
    'Image viewer',
    'Small pictures that open in front of the whole app.',
    (context) => Items([
      for (var index = 0; index < _photos.length; index++)
        StyledThumbnail(images: _photos, index: index),
    ]),
  ),
  Demo(
    'Tooltip',
    'A few words about something, for a mouse or a long press.',
    (context) => StyledTooltip(
      message: 'Hello!',
      child: StyledButton.secondary(
        onPressed: () => say(context, 'Hold it to see the tooltip.'),
        child: const Text('Hover or hold me'),
      ),
    ),
  ),
  Demo(
    'Hover card',
    'More about somebody, before anyone opens their page.',
    (context) => StyledHoverCard(
      builder: (context) => const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Heading('Mara Chen', size: 15),
          Text('Designer in Toronto. She has been here since 2021.'),
        ],
      ),
      child: StyledButton.plain(
        onPressed: () => say(context, 'This would be the page of Mara.'),
        child: const Text('Mara Chen'),
      ),
    ),
  ),
  Demo(
    'Dialog',
    'A small form, or a question that has to be answered first.',
    (context) => Items([
      StyledButton.secondary(
        onPressed: () => _rename(context),
        child: const Text('Rename'),
      ),
      StyledButton.secondary(
        onPressed: () => _delete(context),
        child: const Text('Delete'),
      ),
    ]),
  ),
  Demo(
    'Bottom sheet',
    'Something to choose, close to the thumb. In a wide window, it is in the '
        'middle.',
    (context) => StyledButton.secondary(
      onPressed: () => _chooseColor(context),
      child: const Text('Choose a color'),
    ),
  ),
  Demo(
    'Action sheet',
    'What somebody can do with one thing.',
    (context) => StyledButton.secondary(
      onPressed: () => _chooseAction(context),
      child: const Text('Lake.jpg'),
    ),
  ),
  Demo(
    'Side sheet',
    'Something beside a page, such as the filters of a list.',
    (context) => StyledButton.secondary(
      onPressed: () => _filter(context),
      child: const Text('Filter'),
    ),
  ),
  Demo(
    'Toast',
    'Says that something has happened, and goes away again.',
    (context) => Items([
      StyledButton.secondary(
        onPressed: () => showStyledToast(
          context: context,
          message: 'The photo is gone.',
          actionLabel: 'Undo',
          onAction: () => say(context, 'It is back.'),
        ),
        child: const Text('With an action'),
      ),
      StyledButton.secondary(
        onPressed: () => showStyledToast(
          context: context,
          title: 'Sent',
          message: 'Ada has got your message.',
          tone: StyledTone.success,
        ),
        child: const Text('Success'),
      ),
    ]),
  ),
  Demo(
    'Tour',
    'Shows somebody around, one thing after the other.',
    (context) => const _Notes(),
  ),
];

Future<void> _rename(BuildContext context) async {
  final name = await showStyledDialog<String>(
    context: context,
    title: 'Rename this photo',
    builder: (context) => const _RenameForm(),
  );
  if (name != null && context.mounted) {
    say(context, 'Now it is called "$name".');
  }
}

Future<void> _delete(BuildContext context) async {
  final isSure = await showStyledAlert(
    context: context,
    title: 'Delete this photo?',
    message: 'You can not undo this.',
    actions: const [
      StyledAlertAction(label: 'Cancel', value: false),
      StyledAlertAction(
        label: 'Delete',
        value: true,
        isDestructiveAction: true,
      ),
    ],
  );
  if ((isSure ?? false) && context.mounted) say(context, 'It is gone.');
}

Future<void> _chooseColor(BuildContext context) async {
  final color = await showStyledBottomSheet<String>(
    context: context,
    title: 'Color',
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        for (final color in ['Red', 'Green', 'Blue'])
          StyledButton.secondary(
            onPressed: () => Navigator.pop(context, color),
            child: Text(color),
          ),
      ],
    ),
  );
  if (color != null && context.mounted) {
    say(context, '$color is a good choice.');
  }
}

Future<void> _chooseAction(BuildContext context) async {
  final result = await showStyledActionSheet(
    context: context,
    title: 'Lake.jpg',
    message: 'You took this photo in May.',
    actions: const [
      StyledAlertAction(label: 'Share', value: 'With whom?'),
      StyledAlertAction(label: 'Copy', value: 'There are two of them now.'),
      StyledAlertAction(
        label: 'Delete',
        value: 'It is gone.',
        isDestructiveAction: true,
      ),
    ],
  );
  if (result != null && context.mounted) say(context, result);
}

Future<void> _filter(BuildContext context) => showStyledSideSheet(
  context: context,
  title: 'Filters',
  builder: (context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 16,
    children: [
      for (final filter in ['In stock', 'On sale', 'New'])
        Kept(
          filter == 'In stock',
          builder: (isOn, onChanged) => StyledSwitch(
            value: isOn,
            onChanged: onChanged,
            label: Text(filter),
          ),
        ),
      StyledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Show the shoes'),
      ),
    ],
  ),
);

class _RenameForm extends StatefulWidget {
  const _RenameForm();

  @override
  State<_RenameForm> createState() => _RenameFormState();
}

class _RenameFormState extends State<_RenameForm> {
  final _name = TextEditingController(text: 'Lake');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _finish() => Navigator.pop(context, _name.text);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 20,
    children: [
      StyledTextField(
        controller: _name,
        labelText: 'Name',
        autofocus: true,
        onSubmitted: (_) => _finish(),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 12,
        children: [
          StyledButton.secondary(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          StyledButton(onPressed: _finish, child: const Text('Rename')),
        ],
      ),
    ],
  );
}

class _Notes extends StatefulWidget {
  const _Notes();

  @override
  State<_Notes> createState() => _NotesState();
}

class _NotesState extends State<_Notes> {
  final _search = GlobalKey(), _add = GlobalKey();
  int? _step;

  void _show(int? step) => setState(() => _step = step);

  @override
  Widget build(BuildContext context) => StyledTour(
    step: _step,
    onStepChanged: _show,
    steps: [
      StyledTourStep(
        target: _search,
        title: 'Search',
        message: 'Finds any note by its words, also those in a photo.',
      ),
      StyledTourStep(
        target: _add,
        title: 'A new note',
        message: 'Write it down before you forget it.',
      ),
      const StyledTourStep(
        title: 'All set',
        message: 'Your notes are on all of your devices.',
      ),
    ],
    child: Items([
      StyledButton.secondary(
        onPressed: () => _show(0),
        child: const Text('Show me around'),
      ),
      StyledIconButton(
        key: _search,
        onPressed: () => say(context, 'What are you looking for?'),
        semanticLabel: 'Search',
        icon: const Icon(Icons.search),
      ),
      StyledButton(
        key: _add,
        onPressed: () => say(context, 'Here is an empty page.'),
        icon: const Icon(Icons.add),
        child: const Text('New note'),
      ),
    ]),
  );
}
