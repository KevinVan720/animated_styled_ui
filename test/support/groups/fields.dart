import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart' show find;

import '../app.dart';
import '../group.dart';

Widget _searchField(TextEditingController controller) =>
    StyledSearchField(controller: controller, hintText: 'Search recipes');

Widget _passwordField(TextEditingController controller) =>
    StyledPasswordField(controller: controller, labelText: 'Password');

Widget _otpField(TextEditingController controller) =>
    StyledOtpField(controller: controller, labelText: 'Code', length: 4);

Doing _type(String text) =>
    (tester) => tester.enterText(find.byType(EditableText), text);

/// Types something, and waits until a server has answered.
Doing _ask(String text) => (tester) async {
  await tester.enterText(find.byType(EditableText), text);
  await tester.pump(const Duration(milliseconds: 300));
};

Widget _suggestingField(TextEditingController controller) => StyledTextField(
  labelText: 'Answer',
  controller: controller,
  suggestion: ' for the map',
);

const _people = RawMentionTrigger(
  '@',
  label: 'People',
  options: [
    RawMentionOption('@Ada', title: 'Ada', subtitle: 'Printing'),
    RawMentionOption('@Bo', title: 'Bo', subtitle: 'Design'),
  ],
);

/// Everything that somebody fills in, except for the pickers.
final fields = Group(
  size: const Size(300, 200),
  // For a screen reader, a rating is a slider. But it has no thumb.
  scales: const {'rating', 'rating with halves'},
  onPage: {
    'checkbox': () => Keeper<bool?>(
      true,
      builder: (value, onChanged) => StyledCheckbox(
        value: value,
        onChanged: onChanged,
        label: const Text('News'),
      ),
    ),
    'checkbox without a label': () => Keeper<bool?>(
      false,
      builder: (value, onChanged) => StyledCheckbox(
        value: value,
        onChanged: onChanged,
        semanticLabel: 'News',
      ),
    ),
    'radios': () => Keeper<int?>(
      1,
      builder: (value, onChanged) => StyledRadioGroup<int>(
        value: value,
        onChanged: onChanged,
        semanticLabel: 'Size',
        options: const {1: 'Small', 2: 'Large'},
      ),
    ),
    'radios with a label': () => Keeper<int?>(
      null,
      builder: (value, onChanged) => StyledRadioGroup<int>(
        labelText: 'Fruit',
        errorText: 'Please choose one.',
        required: true,
        direction: Axis.horizontal,
        value: value,
        onChanged: onChanged,
        options: const {1: 'Apple', 2: 'Pear', 3: 'Plum'},
      ),
    ),
    'checkbox group': () => Keeper(
      const {'news'},
      builder: (values, onChanged) => StyledCheckboxGroup<String>(
        labelText: 'Alerts',
        helperText: 'Only by email.',
        selectAllLabel: 'All',
        options: const {'orders': 'Orders', 'news': 'Offers'},
        values: values,
        onChanged: onChanged,
      ),
    ),
    'switch': () => Keeper(
      true,
      builder: (value, onChanged) => StyledSwitch(
        value: value,
        onChanged: onChanged,
        label: const Text('WiFi'),
      ),
    ),
    'switch without a label': () => Keeper(
      false,
      builder: (value, onChanged) => StyledSwitch(
        value: value,
        onChanged: onChanged,
        semanticLabel: 'WiFi',
      ),
    ),
    'slider': () => Keeper(
      0.4,
      builder: (value, onChanged) => StyledSlider(
        value: value,
        onChanged: onChanged,
        semanticLabel: 'Volume',
      ),
    ),
    'range slider': () => Keeper(
      const RawRangeValues(0.2, 0.7),
      builder: (value, onChanged) => StyledRangeSlider(
        values: value,
        onChanged: onChanged,
        startSemanticLabel: 'From',
        endSemanticLabel: 'To',
      ),
    ),
    'rating': () => Keeper(
      3.0,
      builder: (value, onChanged) =>
          StyledRating(value: value, onChanged: onChanged),
    ),
    'rating with halves': () => Keeper(
      2.5,
      builder: (value, onChanged) => StyledField(
        labelText: 'Your stay',
        child: StyledRating(
          value: value,
          onChanged: onChanged,
          allowHalf: true,
        ),
      ),
    ),
    'score': () => const StyledRating(value: 4.3, readOnly: true),
    'segmented button': () => Keeper(
      'day',
      builder: (value, onChanged) => StyledSegmentedButton(
        options: const {'day': Text('Day'), 'week': Text('Week')},
        value: value,
        onChanged: onChanged,
        semanticLabel: 'View',
      ),
    ),
    'text field': () => const StyledTextField(
      labelText: 'Email',
      hintText: 'you@example.com',
      helperText: 'Only for receipts.',
    ),
    'text field with an error': () => const StyledTextField(
      labelText: 'Email',
      initialValue: 'ada',
      errorText: 'This has no @.',
    ),
    'text field for several lines': () =>
        const StyledTextField(labelText: 'About you', minLines: 2, maxLines: 4),
    'text field with add-ons': () => const StyledTextField(
      labelText: 'Website',
      initialValue: 'example',
      prefixText: 'https://',
      suffixText: '.com',
    ),
    'text field that suggests something': () =>
        const Prefilled('Thank you', builder: _suggestingField),
    'mentions': () => const _Comment(),
    'search field': () => const StyledSearchField(hintText: 'Search recipes'),
    'search field with a text': () =>
        const Prefilled('soup', builder: _searchField),
    'password field': () => const Prefilled('secret', builder: _passwordField),
    'code field': () => const Prefilled('28', builder: _otpField),
    'number field': () => Keeper<double?>(
      2,
      builder: (value, onChanged) => StyledNumberField(
        labelText: 'Guests',
        value: value,
        onChanged: onChanged,
        min: 1,
        max: 8,
      ),
    ),
    'empty number field': () => Keeper<double?>(
      null,
      builder: (value, onChanged) => StyledNumberField(
        labelText: 'Weight',
        hintText: 'None yet',
        helperText: 'In the evening.',
        suffixText: 'kg',
        value: value,
        onChanged: onChanged,
      ),
    ),
    'select': () => Keeper<String?>(
      's',
      builder: (value, onChanged) => StyledSelect<String>(
        labelText: 'Size',
        options: const {'s': 'Small', 'l': 'Large'},
        value: value,
        onChanged: onChanged,
      ),
    ),
    'empty select': () => Keeper<String?>(
      null,
      builder: (value, onChanged) => StyledSelect<String>(
        labelText: 'Size',
        hintText: 'Choose one',
        helperText: 'It can be changed.',
        options: const {'s': 'Small', 'l': 'Large'},
        value: value,
        onChanged: onChanged,
      ),
    ),
    'combobox': () => Keeper<String?>(
      'osl',
      builder: (value, onChanged) => StyledCombobox<String>(
        labelText: 'City',
        options: const {'osl': 'Oslo', 'rom': 'Rome'},
        value: value,
        onChanged: onChanged,
      ),
    ),
    'empty combobox': () => Keeper<String?>(
      null,
      builder: (value, onChanged) => StyledCombobox<String>(
        labelText: 'City',
        hintText: 'Where to?',
        helperText: 'Trains leave every day.',
        search: (_) async => throw Exception('No internet'),
        value: value,
        onChanged: onChanged,
      ),
    ),
    'multi-select': () => Keeper(
      const {'osl', 'rom'},
      builder: (values, onChanged) => StyledMultiSelect<String>(
        labelText: 'Cities',
        options: const {'osl': 'Oslo', 'rom': 'Rome', 'kyo': 'Kyoto'},
        values: values,
        onChanged: onChanged,
      ),
    ),
    'empty multi-select': () => Keeper(
      const <String>{},
      builder: (values, onChanged) => StyledMultiSelect<String>(
        labelText: 'People',
        hintText: 'Invite somebody',
        helperText: 'Or write a new name.',
        options: const {'ada': 'Ada', 'ben': 'Ben'},
        onCreate: (text) => text,
        values: values,
        onChanged: onChanged,
      ),
    ),
    'field': () => StyledField(
      labelText: 'Terms',
      helperText: 'You have to accept them.',
      child: Keeper<bool?>(
        false,
        builder: (value, onChanged) => StyledCheckbox(
          value: value,
          onChanged: onChanged,
          label: const Text('I accept them'),
        ),
      ),
    ),
    'file upload': () => StyledFileUpload(
      onPressed: () {},
      labelText: 'Photos',
      hintText: 'Drop them here',
      buttonLabel: 'Choose',
    ),
    'file upload with a file over it': () => StyledFileUpload(
      onPressed: () {},
      isDragging: true,
      hintText: 'Drop it here',
      buttonLabel: 'Choose',
    ),
    'file on its way': () => Keeper(
      const ['beach.jpg'],
      builder: (names, onChanged) => StyledFileUpload(
        onPressed: () => onChanged(const ['beach.jpg']),
        buttonLabel: 'Choose',
        style: const Style(padding: EdgeInsets.all(8)),
        files: [
          for (final name in names)
            StyledUploadFile(name: name, bytes: 2400000, progress: 0.4),
        ],
        onRemoved: (_) => onChanged(const []),
      ),
    ),
    'file that can be opened': () => StyledFileUpload(
      onPressed: () {},
      buttonLabel: 'Choose',
      style: const Style(padding: EdgeInsets.all(8)),
      files: [
        StyledUploadFile(
          name: 'beach.jpg',
          detailText: '2.4 MB · Maya',
          onPressed: () {},
        ),
      ],
      onRemoved: (_) {},
    ),
    'file with an error': () => StyledFileUpload(
      onPressed: () {},
      buttonLabel: 'Choose',
      style: const Style(padding: EdgeInsets.all(8)),
      files: const [
        StyledUploadFile(name: 'notes.pdf', errorText: 'It is no photo.'),
      ],
      onRemoved: (_) {},
    ),
  },
  inFront: {
    'list of a select': Opening(
      tapOn('Small'),
      opener: 'select',
      part: 'menu',
      text: 'Large',
    ),
    'list of a combobox': Opening(
      tapOn('Oslo'),
      opener: 'combobox',
      part: 'menu',
      text: 'Rome',
    ),
    'list of a multi-select': Opening(
      tapOn('Oslo'),
      opener: 'multi-select',
      part: 'menu',
      text: 'Kyoto',
    ),
    'list of mentions': Opening(
      (tester) async {
        final controller = tester
            .widget<EditableText>(find.byType(EditableText))
            .controller;
        await tester.tap(find.byType(EditableText));
        await tester.pump();
        await tester.enterText(
          find.byType(EditableText),
          '${controller.text}\n@',
        );
        // It opens after the frame in which the field has the sign.
        await tester.pump();
      },
      opener: 'mentions',
      part: 'menu',
      text: 'Bo',
    ),
    'list with a new option': Opening(
      _type('A'),
      opener: 'empty multi-select',
      part: 'menu',
      text: 'Ada',
    ),
    'list without an option': Opening(
      _type('x'),
      opener: 'combobox',
      part: 'menu',
      text: 'No results',
    ),
    'list without an answer': Opening(
      _ask('x'),
      opener: 'empty combobox',
      part: 'menu',
      text: 'Try again',
    ),
  },
  parts: const {
    'checkbox': ThemePart(
      'checkbox',
      kind: PartKind.mark,
      usual: Style(width: 20, height: 20),
    ),
    'checkboxMark': ThemePart(
      'checkbox',
      kind: PartKind.mark,
      usual: Style(width: 12, height: 12),
    ),
    'checkboxLabel': ThemePart('checkbox', texts: ['News']),
    'radio': ThemePart(
      'radios',
      kind: PartKind.mark,
      usual: Style(width: 20, height: 20),
    ),
    'radioMark': ThemePart(
      'radios',
      kind: PartKind.mark,
      usual: Style(width: 8, height: 8),
    ),
    'radioLabel': ThemePart('radios'),
    'switchTrack': ThemePart(
      'switch',
      kind: PartKind.track,
      usual: Style(width: 44, height: 26, padding: EdgeInsets.all(3)),
      least: Size(60, 40),
    ),
    'switchThumb': ThemePart(
      'switch',
      kind: PartKind.mark,
      usual: Style(width: 20, height: 20),
      slides: true,
    ),
    'switchLabel': ThemePart('switch'),
    'slider': ThemePart(
      'slider',
      kind: PartKind.track,
      usual: Style(height: 4),
      hasMargin: true,
      least: Size(0, 30),
    ),
    'sliderFill': ThemePart('slider', kind: PartKind.fill),
    'sliderThumb': ThemePart(
      'slider',
      kind: PartKind.mark,
      usual: Style(width: 20, height: 20),
      slides: true,
    ),
    'rating': ThemePart('rating', hasMargin: true),
    'ratingMark': ThemePart(
      'rating',
      kind: PartKind.mark,
      usual: Style(width: 24, height: 24),
    ),
    'segmentedButton': ThemePart(
      'segmented button',
      texts: ['Week'],
      hasMargin: true,
    ),
    'segment': ThemePart(
      'segmented button',
      usual: Style(
        minHeight: 34,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      ),
    ),
    'segmentIndicator': ThemePart(
      'segmented button',
      kind: PartKind.indicator,
      texts: ['Day'],
      slides: true,
    ),
    // The 8 above and below the text scroll with it.
    'textField': ThemePart(
      'text field',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsetsDirectional.symmetric(horizontal: 12),
      ),
      texts: ['you@example.com'],
      textsIn: {
        'text field with an error': ['ada'],
        'combobox': ['Oslo'],
        'empty combobox': ['Where to?'],
        'empty multi-select': ['Invite somebody'],
      },
      hasMargin: true,
    ),
    'select': ThemePart(
      'select',
      usual: Style(
        minHeight: 40,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      texts: ['Small'],
      textsIn: {
        'empty select': ['Choose one'],
      },
      hasMargin: true,
    ),
    // See mentions_test.dart, because this is a part of the text.
    'mention': ThemePart('mentions', kind: PartKind.color, isBox: false),
    'fieldLabel': ThemePart(
      'text field',
      usual: Style(
        textStyle: TextStyle(fontSize: 13),
        padding: EdgeInsets.only(bottom: 6),
      ),
    ),
    'fieldHint': ThemePart('text field', kind: PartKind.color),
    'fieldHelper': ThemePart(
      'text field',
      usual: Style(textStyle: TextStyle(fontSize: 12.5)),
    ),
    'searchField': ThemePart(
      'search field',
      usual: Style(minHeight: 40),
      texts: ['Search recipes'],
      textsIn: {
        'search field with a text': ['soup'],
      },
      hasMargin: true,
    ),
    'innerButton': ThemePart(
      'search field with a text',
      usual: Style(
        minWidth: 26,
        minHeight: 26,
        padding: EdgeInsets.all(4),
        textStyle: TextStyle(fontSize: 13),
      ),
    ),
    'otpSlot': ThemePart(
      'code field',
      usual: Style(
        width: 40,
        minHeight: 48,
        textStyle: TextStyle(fontSize: 20),
      ),
      texts: ['2'],
    ),
    'fieldAddOn': ThemePart(
      'text field with add-ons',
      usual: Style(padding: EdgeInsetsDirectional.only(end: 6)),
      texts: ['https://', '.com'],
    ),
    'dropZone': ThemePart(
      'file upload',
      usual: Style(padding: EdgeInsets.all(20), painter: DashedBorder()),
      texts: ['Drop them here'],
      hasMargin: true,
    ),
    'uploadFile': ThemePart(
      'file on its way',
      usual: Style(minHeight: 44),
      texts: ['beach.jpg'],
    ),
  },
  moves: {
    'checkbox': (tapOn('News'), tapOn('News')),
    'radios': (tapOn('Large'), tapOn('Small')),
    'checkbox group': (tapOn('All'), tapOn('All')),
    'switch': (tapOn('WiFi'), tapOn('WiFi')),
    'segmented button': (tapOn('Week'), tapOn('Day')),
    'rating': (tapAt(266, 210), tapAt(154, 210)),
    'slider': (tapAt(330, 210), tapAt(80, 210)),
    'range slider': (tapAt(60, 210), tapAt(360, 210)),
    'select': (tapOn('Small'), tapAt(5, 5)),
    'combobox': (tapOn('Oslo'), tapAt(5, 5)),
    'multi-select': (tapOn('Oslo'), tapAt(5, 5)),
    'file on its way': (tapAt(358, 261), tapOn('Choose')),
  },
);

/// A comment with somebody in it.
class _Comment extends StatefulWidget {
  const _Comment();

  @override
  State<_Comment> createState() => _CommentState();
}

class _CommentState extends State<_Comment> {
  final _controller = RawMentionsController(
    text: 'Ask @Ada first',
    mentions: const [RawMention(start: 4, text: '@Ada', sign: '@')],
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StyledMentions(
    triggers: const [_people],
    child: StyledTextField(
      labelText: 'Comment',
      controller: _controller,
      minLines: 2,
      maxLines: null,
    ),
  );
}
