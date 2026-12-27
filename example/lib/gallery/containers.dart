import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'demo.dart';

final containerDemos = [
  Demo(
    'Card',
    'Things that belong together. All of it can be a button.',
    (context) => StyledCard(
      onPressed: () => say(context, 'Cut the onions first.'),
      child: Row(
        spacing: 12,
        children: [
          const Expanded(child: Text('Lentil soup with lemon, 25 minutes')),
          Kept(
            false,
            builder: (isSaved, onChanged) => StyledIconButton(
              icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_outline),
              semanticLabel: 'Save',
              selected: isSaved,
              onPressed: () => onChanged(!isSaved),
            ),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'List tile',
    'One row of a list, with more behind it.',
    (context) => StyledListTile(
      leading: const Icon(Icons.mail_outline),
      title: const Text('Ana Costa'),
      subtitle: const Text('The tickets for Friday are here.'),
      trailing: const Text('9:41'),
      showArrow: true,
      onPressed: () => say(context, 'Ana has written to you.'),
    ),
  ),
  Demo(
    'List section',
    'Some rows about the same thing, in one box.',
    (context) => Kept(
      true,
      builder: (hasWifi, onChanged) => StyledListSection(
        headerText: 'Network',
        footerText: 'Known networks are joined on their own.',
        children: [
          StyledListTile(
            key: const ValueKey('Wi-Fi'),
            leading: const Icon(Icons.wifi),
            title: const Text('Wi-Fi'),
            trailing: StyledSwitch(value: hasWifi, onChanged: onChanged),
          ),
          if (hasWifi)
            StyledListTile(
              key: const ValueKey('Name'),
              leading: const Icon(Icons.home_outlined),
              title: const Text('Network name'),
              trailing: const Text('Attic'),
              showArrow: true,
              onPressed: () => say(context, 'There is only this one.'),
            ),
          StyledListTile(
            key: const ValueKey('Bluetooth'),
            leading: const Icon(Icons.bluetooth),
            title: const Text('Bluetooth'),
            trailing: const Text('Off'),
            showArrow: true,
            onPressed: () => say(context, 'It is off.'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Section header',
    'The title of a part of a page.',
    (context) => StyledSectionHeader(
      title: 'Photos',
      trailing: StyledButton.plain(
        onPressed: () => say(context, 'These are all.'),
        child: const Text('Show all'),
      ),
    ),
  ),
  Demo(
    'Separator',
    'A line between two things.',
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        StyledButton(
          onPressed: () => say(context, 'Welcome back.'),
          child: const Text('Sign in'),
        ),
        const StyledSeparator(label: Text('or')),
        StyledButton.secondary(
          onPressed: () => say(context, 'Welcome.'),
          child: const Text('Create an account'),
        ),
      ],
    ),
  ),
  Demo(
    'Media',
    'A picture that has its place before it has loaded.',
    (context) => const StyledMedia(
      image: AssetImage('assets/bay.png'),
      semanticLabel: 'The sun goes down behind the hills of a bay',
      caption: Text('The bay on our last day'),
    ),
  ),
  Demo(
    'Description list',
    'Names with what belongs to them.',
    (context) => const StyledDescriptionList(
      items: [
        StyledDescription(term: 'Order', description: Text('4021')),
        StyledDescription(term: 'Sent to', description: Text('Ana Costa')),
        StyledDescription(
          term: 'Paid with',
          description: Text('Card, ends in 4242'),
        ),
      ],
    ),
  ),
  Demo(
    'Timeline',
    'What has happened, one after the other.',
    (context) => Kept(
      false,
      builder: (isDelivered, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledTimeline(
            entries: [
              const StyledTimelineEntry(
                title: Text('Packed'),
                timeText: 'Monday, 16:10',
              ),
              const StyledTimelineEntry(
                title: Text('On its way'),
                timeText: 'Tuesday, 8:25',
                child: Text('It comes with a cargo bike.'),
              ),
              if (isDelivered)
                const StyledTimelineEntry(
                  title: Text('Delivered'),
                  timeText: 'Tuesday, 14:02',
                  tone: StyledTone.success,
                ),
            ],
          ),
          StyledButton.secondary(
            onPressed: () => onChanged(!isDelivered),
            child: Text(isDelivered ? 'Send it back' : 'Deliver it'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Message bubble',
    'What people write to each other.',
    (context) => Kept(
      RawChatStatus.failed,
      builder: (status, onChanged) => Column(
        children: [
          StyledMessageBubble(
            text: 'Are we still on for tonight?',
            sender: 'Ana',
            position: RawChatRunPosition.first,
            time: DateTime(2026, 11, 12, 18, 2),
          ),
          StyledMessageBubble(
            text: 'I can also come to you.',
            sender: 'Ana',
            position: RawChatRunPosition.last,
            time: DateTime(2026, 11, 12, 18, 2),
          ),
          StyledMessageBubble(
            text: 'Yes, see you at eight!',
            outgoing: true,
            time: DateTime(2026, 11, 12, 18, 4),
            status: status,
            onRetry: () => onChanged(RawChatStatus.delivered),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Empty state',
    'What there is to see before the first thing is there.',
    (context) => StyledEmptyState(
      icon: const Icon(Icons.menu_book),
      title: 'No books yet',
      message: 'Those that you want to read appear here.',
      actions: [
        StyledButton(
          onPressed: () => say(context, 'Which one?'),
          child: const Text('Add a book'),
        ),
      ],
    ),
  ),
  Demo(
    'Accordion',
    'Questions with answers that open below them.',
    (context) => const StyledAccordion(
      initiallyExpanded: {0},
      children: [
        StyledDisclosure(
          title: 'Does it need Material?',
          child: Text('No, but it also works in a Material app.'),
        ),
        StyledDisclosure(
          title: 'What if I only want one of them?',
          child: Text('Then only use that one. They do not need each other.'),
        ),
        StyledDisclosure(
          title: 'Can I draw something myself?',
          child: Text('Yes. The look "Sketch" does that.'),
        ),
      ],
    ),
  ),
  Demo(
    'Disclosure',
    'More about something, if somebody wants to know it.',
    (context) => const StyledDisclosure(
      title: 'Advanced',
      child: Text('Only for people who know what they are doing.'),
    ),
  ),
];
