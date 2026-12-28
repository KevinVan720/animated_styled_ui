import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../sign_up_form.dart';
import 'demo.dart';

const _cities = {
  'lag': 'Lagos',
  'lim': 'Lima',
  'lis': 'Lisbon',
  'osl': 'Oslo',
  'pra': 'Prague',
  'rom': 'Rome',
  'seo': 'Seoul',
  'syd': 'Sydney',
};

const _labels = ['Bug', 'Design', 'Docs', 'Idea', 'Later', 'Urgent'];

const _answers = [
  'Thank you for your message!',
  'Sorry, I have to go.',
  'See you on Monday.',
];

Future<Map<String, String>> _findCities(String text) async {
  await Future<void>.delayed(const Duration(milliseconds: 800));
  if (text.contains('x')) throw Exception('The server is asleep.');
  return {
    for (final MapEntry(key: id, value: name) in _cities.entries)
      if (name.toLowerCase().contains(text.toLowerCase())) id: name,
  };
}

final fieldDemos = [
  Demo(
    'Form',
    'Send it, and it goes to the first field with something missing.',
    (context) => const SignUpForm(),
  ),
  Demo(
    'Text field',
    'For a text of any length.',
    (context) => const Column(
      spacing: 16,
      children: [
        StyledTextField(
          labelText: 'Name',
          hintText: 'Ada Lovelace',
          helperText: 'Everybody can see it.',
        ),
        StyledTextField(
          labelText: 'Email',
          initialValue: 'ada@',
          errorText: 'There is something missing after the @.',
          leading: Icon(Icons.mail_outline),
        ),
        StyledTextField(
          labelText: 'Website',
          hintText: 'example.com',
          prefixText: 'https://',
          keyboardType: TextInputType.url,
        ),
        StyledTextField(
          labelText: 'Message',
          hintText: 'What is on your mind?',
          minLines: 3,
          maxLines: 6,
        ),
      ],
    ),
  ),
  Demo(
    'Text field that suggests something',
    'How a text could go on. The tab key or a tap takes that.',
    (context) => Kept(
      'Thank you',
      builder: (text, onChanged) => StyledTextField(
        labelText: 'Answer',
        helperText: 'It knows how to say thank you, sorry and see you.',
        initialValue: 'Thank you',
        onChanged: onChanged,
        suggestion: _answers
            .where((it) => text.isNotEmpty && it.startsWith(text))
            .firstOrNull,
      ),
    ),
  ),
  Demo(
    'Mentions',
    'People after an @, and more things to add after a slash.',
    (context) => const _Comment(),
  ),
  Demo(
    'Search field',
    'Finds things while somebody types.',
    (context) => Kept(
      '',
      builder: (words, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          StyledSearchField(hintText: 'Search cities', onChanged: onChanged),
          for (final city in const ['Lagos', 'Lima', 'Oslo', 'Porto'])
            if (city.toLowerCase().contains(words.toLowerCase())) Text(city),
        ],
      ),
    ),
  ),
  Demo(
    'Password field',
    'Hidden, until somebody wants to check it.',
    (context) => const StyledPasswordField(
      labelText: 'New password',
      helperText: 'At least 12 characters.',
      isNew: true,
    ),
  ),
  Demo(
    'Code field',
    'For the code from a message. A phone can fill it in.',
    (context) => StyledOtpField(
      labelText: 'Code',
      helperText: 'We have sent it to your phone.',
      onCompleted: (code) => say(context, 'Thank you for $code.'),
    ),
  ),
  Demo(
    'Number field',
    'For a number that somebody types, or changes in steps.',
    (context) => Kept<double?>(
      2,
      builder: (guests, onChanged) => StyledNumberField(
        labelText: 'Guests',
        helperText: 'There is space for 8.',
        value: guests,
        onChanged: onChanged,
        min: 1,
        max: 8,
      ),
    ),
  ),
  Demo(
    'Select',
    'One of a few things, in a menu.',
    (context) => Kept<String?>(
      'pear',
      builder: (fruit, onChanged) => StyledSelect(
        labelText: 'Fruit',
        options: const {
          'apple': 'Apple',
          'pear': 'Pear',
          'plum': 'Plum',
          'fig': 'Fig',
        },
        value: fruit,
        onChanged: onChanged,
      ),
    ),
  ),
  Demo(
    'Combobox',
    'One of many things: whoever types finds them faster.',
    (context) => Kept<String?>(
      null,
      builder: (city, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledCombobox(
            labelText: 'From',
            hintText: 'Any city',
            options: _cities,
            value: city,
            onChanged: onChanged,
          ),
          Text(switch (city) {
            final city? => 'The next train from ${_cities[city]} is at 9:40.',
            null => 'Choose where you start.',
          }),
        ],
      ),
    ),
  ),
  Demo(
    'Combobox with a server',
    'It waits for an answer. This server never finds a city with an x.',
    (context) => Kept<String?>(
      null,
      builder: (city, onChanged) => StyledCombobox(
        labelText: 'To',
        hintText: 'Type a city',
        search: _findCities,
        value: city,
        onChanged: onChanged,
      ),
    ),
  ),
  Demo(
    'Multi-select',
    'Several of many things. This one also takes new ones.',
    (context) => Kept(
      const {'Bug', 'Urgent'},
      builder: (labels, onChanged) => StyledMultiSelect(
        labelText: 'Labels',
        hintText: 'Add a label',
        options: {for (final name in _labels) name: name},
        values: labels,
        onChanged: onChanged,
        onCreate: (text) => text,
      ),
    ),
  ),
  Demo(
    'Checkbox',
    'Yes or no.',
    (context) => Kept<bool?>(
      false,
      builder: (isSigned, onChanged) => StyledCheckbox(
        value: isSigned,
        onChanged: onChanged,
        label: const Text('I have read the terms'),
      ),
    ),
  ),
  Demo(
    'Checkbox group',
    'Any number of things, or all of them at once.',
    (context) => Kept(
      const {'olives'},
      builder: (toppings, onChanged) => StyledCheckboxGroup(
        labelText: 'Toppings',
        helperText: 'All of them are vegan.',
        selectAllLabel: 'All toppings',
        options: const {
          'olives': 'Olives',
          'onions': 'Onions',
          'basil': 'Basil',
        },
        values: toppings,
        onChanged: onChanged,
      ),
    ),
  ),
  Demo(
    'Radio group',
    'One of a few things, and all of them can be seen.',
    (context) => Kept<String?>(
      'm',
      builder: (size, onChanged) => StyledRadioGroup(
        labelText: 'Size',
        direction: Axis.horizontal,
        options: const {'s': 'Small', 'm': 'Medium', 'l': 'Large'},
        value: size,
        onChanged: onChanged,
      ),
    ),
  ),
  Demo(
    'Rating',
    'A mark on a short scale. It can also show a score.',
    (context) => Kept(
      4.0,
      builder: (stars, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledField(
            labelText: 'How was your stay?',
            child: StyledRating(value: stars, onChanged: onChanged),
          ),
          StyledRating(
            value: 3.7,
            readOnly: true,
            semanticLabel: 'What others say',
            markStyle: Style(
              width: 16,
              height: 16,
              shape: const CircleBorder(),
              selected: Style(
                color: StyledTheme.of(context).successColor,
                side: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'File upload',
    'For photos and other files, with how far they are.',
    (context) => Kept(
      [
        StyledUploadFile(
          name: 'Lisbon.jpg',
          detailText: '2.4 MB · Maya',
          onPressed: () => say(context, 'This opens Lisbon.jpg.'),
        ),
        const StyledUploadFile(
          name: 'Tram.mov',
          bytes: 84000000,
          progress: 0.6,
        ),
        const StyledUploadFile(
          name: 'Notes.txt',
          errorText: 'This is no photo.',
        ),
      ],
      builder: (files, onChanged) => StyledFileUpload(
        labelText: 'Photos and videos',
        hintText: 'Drop them here',
        helperText: 'Up to 100 MB each.',
        buttonLabel: 'Choose files',
        onPressed: () => onChanged([
          ...files,
          const StyledUploadFile(name: 'Porto.jpg', bytes: 1800000),
        ]),
        files: files,
        onRemoved: (file) => onChanged([...files]..remove(file)),
      ),
    ),
  ),
  Demo(
    'Switch',
    'On or off, at once.',
    (context) => Kept(
      true,
      builder: (isOnline, onChanged) => StyledSwitch(
        value: isOnline,
        onChanged: onChanged,
        label: const Text('Online'),
      ),
    ),
  ),
  Demo(
    'Slider',
    'For a number that nobody needs to know exactly.',
    (context) => Kept(
      0.6,
      builder: (volume, onChanged) => StyledSlider(
        value: volume,
        onChanged: onChanged,
        semanticLabel: 'Volume',
      ),
    ),
  ),
  Demo(
    'Range slider',
    'From one number to another one.',
    (context) => Kept(
      const RawRangeValues(20, 70),
      builder: (price, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StyledRangeSlider(
            values: price,
            max: 100,
            divisions: 20,
            onChanged: onChanged,
            startSemanticLabel: 'Lowest price',
            endSemanticLabel: 'Highest price',
          ),
          Text('From \$${price.start.round()} to \$${price.end.round()}'),
        ],
      ),
    ),
  ),
  Demo(
    'Segmented button',
    'One of two to five views of the same thing.',
    (context) => Kept<String?>(
      'week',
      builder: (view, onChanged) => StyledSegmentedButton(
        options: const {
          'day': Text('Day'),
          'week': Text('Week'),
          'month': Text('Month'),
        },
        value: view,
        onChanged: onChanged,
        semanticLabel: 'View',
      ),
    ),
  ),
];

/// A text with people in it.
class _Comment extends StatefulWidget {
  const _Comment();

  @override
  State<_Comment> createState() => _CommentState();
}

class _CommentState extends State<_Comment> {
  final _text = RawMentionsController(
    text: 'Ask @Grace before ',
    mentions: const [RawMention(start: 4, text: '@Grace', sign: '@')],
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StyledMentions(
    triggers: [
      RawMentionTrigger(
        '@',
        label: 'People',
        options: [
          for (final (name, job) in const [
            ('Ada', 'Mathematics'),
            ('Grace', 'Ships'),
            ('Alan', 'Riddles'),
            ('Radia', 'Bridges'),
          ])
            RawMentionOption(
              '@$name',
              title: name,
              subtitle: job,
              leading: StyledAvatar(
                name: name,
                style: const Style(width: 28, height: 28),
              ),
            ),
        ],
      ),
      RawMentionTrigger(
        '/',
        label: 'Add',
        options: [
          RawMentionOption.list(
            'A day',
            leading: const Icon(Icons.calendar_today_outlined, size: 18),
            options: [
              for (final day in ['today', 'tomorrow', 'Friday'])
                RawMentionOption(
                  day,
                  title: '${day[0].toUpperCase()}${day.substring(1)}',
                ),
            ],
          ),
          RawMentionOption.action(
            'A photo',
            leading: const Icon(Icons.image_outlined, size: 18),
            onSelected: () => say(context, 'Which one?'),
          ),
        ],
      ),
    ],
    child: StyledTextField(
      labelText: 'Comment',
      helperText: 'Type @ or /.',
      controller: _text,
      minLines: 3,
      maxLines: 6,
    ),
  );
}
