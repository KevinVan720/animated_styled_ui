import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../app.dart';
import '../drawn.dart';
import '../fonts.dart';
import '../group.dart';

/// A picture that is there at once.
final _hill = Drawn();

/// Lists, cards and other boxes with something in them.
final containers = Group(
  size: const Size(300, 260),
  onPage: {
    'card': () => const StyledCard(child: Text('Our trip')),
    'card with a button': () => StyledCard(
      onPressed: () {},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Our trip'),
          StyledButton.secondary(onPressed: () {}, child: const Text('Share')),
        ],
      ),
    ),
    'chosen card': () => Keeper(
      true,
      builder: (selected, onChanged) => StyledCard(
        selected: selected,
        onPressed: () => onChanged(!selected),
        child: const Text('Monthly'),
      ),
    ),
    'list tile': () => StyledListTile(
      leading: const Icon(homeIcon),
      title: const Text('Language'),
      subtitle: const Text('For the whole app'),
      trailing: const Text('English'),
      showArrow: true,
      onPressed: () {},
    ),
    'list tile with a switch': () => Keeper(
      true,
      builder: (value, onChanged) => StyledListTile(
        title: const Text('Dark mode'),
        subtitle: value ? const Text('Also at night') : null,
        trailing: StyledSwitch(value: value, onChanged: onChanged),
      ),
    ),
    'list tile with a button and a checkbox': () => Keeper(
      false,
      builder: (value, onChanged) => StyledListTile(
        leading: StyledCheckbox(
          value: value,
          onChanged: onChanged,
          semanticLabel: 'Done',
        ),
        title: const Text('Buy milk'),
        trailing: StyledIconButton(
          icon: const StyledGlyph(RawGlyph.more),
          semanticLabel: 'More',
          onPressed: () {},
        ),
        onPressed: () {},
      ),
    ),
    'chosen list tile': () => Keeper(
      true,
      builder: (selected, onChanged) => StyledListTile(
        title: const Text('Inbox'),
        trailing: selected ? const StyledGlyph(RawGlyph.check) : null,
        selected: selected,
        onPressed: () => onChanged(!selected),
      ),
    ),
    'disabled list tile': () => StyledListTile(
      title: const Text('Mobile data'),
      trailing: const Text(
        'Only if there is no Wi-Fi, and never in another country',
      ),
      enabled: false,
      onPressed: () {},
    ),
    'list section': () => Keeper(
      false,
      builder: (isOn, onChanged) => StyledListSection(
        headerText: 'Network',
        footerText: 'Known networks are joined on their own.',
        children: [
          StyledListTile(
            key: const ValueKey('wifi'),
            title: const Text('Wi-Fi'),
            trailing: StyledSwitch(value: isOn, onChanged: onChanged),
          ),
          if (isOn)
            const StyledListTile(
              key: ValueKey('address'),
              title: Text('Address'),
            ),
          StyledListTile(
            key: const ValueKey('bluetooth'),
            title: const Text('Bluetooth'),
            onPressed: () {},
          ),
        ],
      ),
    ),
    'section header': () => StyledSectionHeader(
      title: 'Photos',
      trailing: StyledButton.plain(
        onPressed: () {},
        child: const Text('Show all'),
      ),
    ),
    'separator': () => const StyledSeparator(),
    'separator with a label': () => const StyledSeparator(label: Text('or')),
    'vertical separator': () => const SizedBox(
      height: 60,
      child: StyledSeparator(direction: Axis.vertical),
    ),
    'accordion': () => const StyledAccordion(
      initiallyExpanded: {0},
      children: [
        StyledDisclosure(title: 'What does it cost?', child: Text('Nothing.')),
        StyledDisclosure(title: 'Who made it?', child: Text('We did.')),
      ],
    ),
    'disclosure': () => const StyledDisclosure(
      title: 'How do I get there?',
      child: Text('Take the bus.'),
    ),
    'media': () => StyledMedia(
      image: _hill,
      aspectRatio: 3 / 2,
      semanticLabel: 'A hill',
      caption: const Text('On our last day'),
    ),
    'thumbnail': () => StyledThumbnail(images: hills, index: 0),
    'thumbnails': () => Wrap(
      spacing: 8,
      children: [
        for (final (index, _) in hills.indexed)
          StyledThumbnail(images: hills, index: index),
      ],
    ),
    'missing media': () => const SizedBox(
      width: 120,
      child: StyledMedia(image: null, aspectRatio: 1),
    ),
    'empty state': () => StyledEmptyState(
      icon: const Icon(homeIcon),
      title: 'No books yet',
      message: 'Those that you save appear here.',
      actions: [
        StyledButton(onPressed: () {}, child: const Text('Add')),
        StyledButton.secondary(onPressed: () {}, child: const Text('Search')),
      ],
    ),
    'description list': () => const StyledDescriptionList(
      items: [
        StyledDescription(term: 'Room', description: Text('Hall')),
        StyledDescription(term: 'Day', description: Text('Monday')),
      ],
    ),
    'description list beside each other': () => const StyledDescriptionList(
      direction: Axis.horizontal,
      items: [
        StyledDescription(term: 'Room', description: Text('Hall')),
        StyledDescription(term: 'Day', description: Text('Monday')),
      ],
    ),
    'timeline': () => Keeper(
      false,
      builder: (isThere, onChanged) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          StyledTimeline(
            entries: [
              StyledTimelineEntry(
                title: const Text('Packed'),
                timeText: '10:00',
                icon: isThere ? const StyledGlyph(RawGlyph.check) : null,
              ),
              if (isThere)
                const StyledTimelineEntry(
                  title: Text('Delivered'),
                  timeText: '14:20',
                  tone: StyledTone.success,
                ),
            ],
          ),
          StyledButton.secondary(
            onPressed: () => onChanged(!isThere),
            child: const Text('Change'),
          ),
        ],
      ),
    ),
    'timeline with icons': () => const StyledTimeline(
      entries: [
        StyledTimelineEntry(
          title: Text('Paid'),
          icon: Icon(homeIcon),
          tone: StyledTone.success,
        ),
        StyledTimelineEntry(
          title: Text('Sent'),
          timeText: '14:20',
          child: Text('With a bike'),
        ),
        StyledTimelineEntry(title: Text('Lost'), tone: StyledTone.error),
      ],
    ),
    'message': () => StyledMessageBubble(
      text: 'Are we still on?',
      sender: 'Ana',
      time: DateTime(2026, 11, 12, 18, 2),
    ),
    'own message': () => StyledMessageBubble(
      text: 'Yes, at six',
      outgoing: true,
      time: DateTime(2026, 11, 12, 18, 4),
      status: RawChatStatus.read,
    ),
    'message that was not sent': () => StyledMessageBubble(
      text: 'I have the tickets',
      outgoing: true,
      time: DateTime(2026, 11, 12, 18, 5),
      status: RawChatStatus.failed,
      onRetry: () {},
    ),
    'group of messages': () => const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StyledMessageBubble(
          text: 'One',
          position: RawChatRunPosition.first,
          sender: 'Ana',
        ),
        StyledMessageBubble(text: 'Two', position: RawChatRunPosition.middle),
        StyledMessageBubble(text: 'Three', position: RawChatRunPosition.last),
        StyledMessageBubble(
          text: 'One',
          position: RawChatRunPosition.first,
          outgoing: true,
        ),
        StyledMessageBubble(
          text: 'Two',
          position: RawChatRunPosition.last,
          outgoing: true,
        ),
      ],
    ),
  },
  parts: const {
    'card': ThemePart(
      'card with a button',
      usual: Style(padding: EdgeInsets.all(16)),
      texts: ['Our trip'],
      hasMargin: true,
    ),
    'listTile': ThemePart(
      'list tile',
      // The texts have 4 more above and below. See list_test.dart.
      usual: Style(
        minHeight: 48,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      texts: ['Language', 'For the whole app', 'English'],
      textsIn: {
        'list tile with a switch': ['Dark mode', 'Also at night'],
      },
      hasMargin: true,
    ),
    'listTileSubtitle': ThemePart(
      'list tile',
      kind: PartKind.text,
      usual: Style(textStyle: TextStyle(fontSize: 12.5)),
    ),
    'listSection': ThemePart(
      'list section',
      texts: ['Bluetooth'],
      hasMargin: true,
    ),
    'sectionHeader': ThemePart(
      'section header',
      usual: Style(padding: EdgeInsets.only(bottom: 8)),
      texts: ['Photos'],
      textsIn: {
        'list section': ['Network'],
      },
    ),
    'sectionFooter': ThemePart(
      'list section',
      usual: Style(
        padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
        textStyle: TextStyle(fontSize: 12.5),
      ),
      texts: ['Known networks are joined on their own.'],
    ),
    'separator': ThemePart(
      'separator',
      kind: PartKind.color,
      usual: Style(height: 1),
    ),
    'media': ThemePart('media', kind: PartKind.color),
    'thumbnail': ThemePart(
      'thumbnail',
      kind: PartKind.mark,
      usual: Style(width: 96, height: 96),
      hasMargin: true,
    ),
    'mediaCaption': ThemePart(
      'media',
      usual: Style(
        padding: EdgeInsets.only(top: 8),
        textStyle: TextStyle(fontSize: 12.5),
      ),
      texts: ['On our last day'],
    ),
    'emptyState': ThemePart(
      'empty state',
      // Its padding is in the part that scrolls. See status_test.dart.
      usual: Style(maxWidth: 400),
      texts: ['No books yet', 'Those that you save appear here.'],
    ),
    'emptyStateTitle': ThemePart(
      'empty state',
      kind: PartKind.text,
      usual: Style(textStyle: TextStyle(fontSize: 16)),
    ),
    'descriptionTerm': ThemePart('description list', texts: ['Room']),
    'description': ThemePart('description list', texts: ['Hall']),
    'timelineMark': ThemePart(
      'timeline',
      kind: PartKind.mark,
      usual: Style(width: 10, height: 10),
    ),
    'timelineLine': ThemePart(
      'timeline with icons',
      kind: PartKind.color,
      usual: Style(width: 2),
    ),
    'timelineTime': ThemePart(
      'timeline',
      usual: Style(textStyle: TextStyle(fontSize: 12.5)),
      texts: ['10:00'],
    ),
    'messageBubble': ThemePart(
      'message',
      usual: Style(padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
      texts: ['Are we still on?'],
    ),
    'messageNote': ThemePart(
      'message',
      usual: Style(textStyle: TextStyle(fontSize: 12)),
      texts: ['Ana'],
    ),
    'accordion': ThemePart('accordion', hasMargin: true),
    'disclosure': ThemePart(
      'accordion',
      texts: ['What does it cost?', 'Nothing.'],
    ),
    'disclosureTitle': ThemePart(
      'accordion',
      usual: Style(
        minHeight: 48,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    ),
    'disclosureBody': ThemePart(
      'accordion',
      usual: Style(padding: EdgeInsets.fromLTRB(12, 4, 12, 16)),
    ),
  },
  moves: {
    'chosen card': (tapOn('Monthly'), tapOn('Monthly')),
    'list tile with a switch': (tapOn('Dark mode'), tapOn('Dark mode')),
    'chosen list tile': (tapOn('Inbox'), tapOn('Inbox')),
    'list section': (tapOn('Wi-Fi'), tapOn('Wi-Fi')),
    'timeline': (tapOn('Change'), tapOn('Change')),
    'accordion': (tapOn('Who made it?'), tapOn('Who made it?')),
    'disclosure': (tapOn('How do I get there?'), tapOn('How do I get there?')),
  },
);
