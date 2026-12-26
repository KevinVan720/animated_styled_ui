import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import 'section.dart';

/// Every component once. None of them has a style of its own, so all of them
/// look as the theme says.
class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key});

  @override
  State<ComponentsPage> createState() => _ComponentsPageState();
}

class _ComponentsPageState extends State<ComponentsPage> {
  bool _isBold = true, _isOnline = true;
  final _toppings = {'Olives'};
  String? _size = 'm', _fruit = 'pear', _sorting = 'Name';
  double _volume = 0.6;
  RawRangeValues _price = const RawRangeValues(20, 70);
  String _view = 'week';
  Set<String> _days = {'sa', 'su'};
  int _tab = 0;

  void _say(String message, {String? action}) => showStyledToast(
    context: context,
    message: message,
    actionLabel: action,
    onAction: action == null ? null : () => _say('It is back.'),
  );

  @override
  Widget build(BuildContext context) {
    final sections = [
      _buttons(),
      _choices(),
      _sliders(),
      _fields(),
      _popups(),
      _surfaces(),
      _segments(),
      _questions(),
      _progress(),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / 400).floor().clamp(1, 3);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 40,
            children: [
              for (var column = 0; column < columns; column++)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (
                        var index = column;
                        index < sections.length;
                        index += columns
                      )
                        sections[index],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buttons() => Section(
    'Buttons',
    children: [
      Items([
        StyledButton(
          onPressed: () => _say('It is saved.'),
          child: const Text('Save'),
        ),
        StyledButton.secondary(
          onPressed: () => _say('Nothing has changed.'),
          child: const Text('Cancel'),
        ),
        const StyledButton(onPressed: null, child: Text('Disabled')),
        StyledToggle(
          selected: _isBold,
          onChanged: (isBold) => setState(() => _isBold = isBold),
          child: const Text('Bold'),
        ),
      ]),
    ],
  );

  Widget _choices() {
    const all = ['Olives', 'Onions'];
    return Section(
      'Choices',
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StyledCheckbox(
              // Null means that some of them are chosen.
              value: _toppings.isEmpty
                  ? false
                  : _toppings.length == all.length
                  ? true
                  : null,
              onChanged: (value) => setState(() {
                value ? _toppings.addAll(all) : _toppings.clear();
              }),
              label: const Text('All toppings'),
            ),
            for (final topping in all)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 30),
                child: StyledCheckbox(
                  value: _toppings.contains(topping),
                  onChanged: (value) => setState(() {
                    value ? _toppings.add(topping) : _toppings.remove(topping);
                  }),
                  label: Text(topping),
                ),
              ),
          ],
        ),
        StyledRadioGroup(
          value: _size,
          onChanged: (size) => setState(() => _size = size),
          semanticLabel: 'Size',
          child: const Wrap(
            spacing: 20,
            children: [
              StyledRadio(value: 's', label: Text('Small')),
              StyledRadio(value: 'm', label: Text('Medium')),
              StyledRadio(value: 'l', label: Text('Large')),
            ],
          ),
        ),
        StyledSwitch(
          value: _isOnline,
          onChanged: (isOnline) => setState(() => _isOnline = isOnline),
          label: const Text('Online'),
        ),
      ],
    );
  }

  Widget _sliders() => Section(
    'Sliders',
    children: [
      StyledSlider(
        value: _volume,
        onChanged: (volume) => setState(() => _volume = volume),
        semanticLabel: 'Volume',
      ),
      StyledRangeSlider(
        values: _price,
        max: 100,
        divisions: 20,
        onChanged: (price) => setState(() => _price = price),
        startSemanticLabel: 'Lowest price',
        endSemanticLabel: 'Highest price',
      ),
      Text('From \$${_price.start.round()} to \$${_price.end.round()}'),
    ],
  );

  Widget _progress() => Section(
    'Progress',
    children: [
      StyledProgressBar(value: _volume, semanticLabel: 'As far as the slider'),
      const StyledProgressBar(value: null, semanticLabel: 'Search'),
    ],
  );

  Widget _fields() => Section(
    'Fields',
    children: [
      const StyledTextField(
        labelText: 'Name',
        hintText: 'Ada Lovelace',
        helperText: 'Everybody can see it.',
      ),
      const StyledTextField(
        labelText: 'Email',
        initialValue: 'ada@',
        errorText: 'There is something missing after the @.',
        leading: Icon(Icons.mail_outline),
      ),
      StyledSelect(
        labelText: 'Fruit',
        options: const {
          'apple': 'Apple',
          'pear': 'Pear',
          'plum': 'Plum',
          'fig': 'Fig',
        },
        value: _fruit,
        onChanged: (fruit) => setState(() => _fruit = fruit),
      ),
    ],
  );

  Widget _segments() => Section(
    'Segments and tabs',
    children: [
      StyledSegmentedButton(
        options: const {
          'day': Text('Day'),
          'week': Text('Week'),
          'month': Text('Month'),
        },
        value: _view,
        onChanged: (view) => setState(() => _view = view),
        semanticLabel: 'View',
      ),
      StyledSegmentedButton.multiple(
        options: const {'fr': Text('Fr'), 'sa': Text('Sa'), 'su': Text('Su')},
        values: _days,
        onChanged: (days) => setState(() => _days = days),
        semanticLabel: 'Days',
      ),
      StyledTabBar(
        tabs: const [
          StyledTab('Posts'),
          StyledTab('Photos'),
          StyledTab('Info'),
        ],
        index: _tab,
        onChanged: (tab) => setState(() => _tab = tab),
      ),
      Text(const ['Three new ones.', 'None so far.', 'Since 2021.'][_tab]),
    ],
  );

  Widget _popups() => Section(
    'Beside a button',
    children: [
      Items([
        StyledMenuButton(
          items: [
            for (final sorting in ['Name', 'Date', 'Size'])
              StyledMenuItem(
                sorting,
                selected: sorting == _sorting,
                onPressed: () => setState(() => _sorting = sorting),
              ),
            StyledMenuItem(
              'Delete all',
              leading: const Icon(Icons.delete_outline),
              startsGroup: true,
              isDestructive: true,
              onPressed: () => _say('All of them are gone.', action: 'Undo'),
            ),
          ],
          child: const Text('Menu'),
        ),
        StyledPopover.secondary(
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
          child: const Text('Popover'),
        ),
        StyledTooltip(
          message: 'Hello!',
          child: StyledButton.secondary(
            onPressed: () => _say('Hold it to see the tooltip.'),
            child: const Text('Tooltip'),
          ),
        ),
      ]),
    ],
  );

  Widget _surfaces() => Section(
    'In front of the page',
    children: [
      Items([
        StyledButton.secondary(
          onPressed: _openDialog,
          child: const Text('Dialog'),
        ),
        StyledButton.secondary(
          onPressed: _openAlert,
          child: const Text('Alert'),
        ),
        StyledButton.secondary(
          onPressed: _openSheet,
          child: const Text('Sheet'),
        ),
        StyledButton.secondary(
          onPressed: () => _say('The photo is gone.', action: 'Undo'),
          child: const Text('Toast'),
        ),
      ]),
    ],
  );

  Future<void> _openDialog() async {
    final name = await showStyledDialog<String>(
      context: context,
      semanticLabel: 'Rename',
      builder: (context) => const _RenameForm(),
    );
    if (name != null) _say('Now it is called "$name".');
  }

  Future<void> _openAlert() async {
    final isSure = await showStyledAlert(
      context: context,
      title: 'Delete this photo?',
      message: 'You can not undo this.',
      actions: const [
        StyledAlertAction('Cancel', value: false),
        StyledAlertAction('Delete', value: true, isDestructive: true),
      ],
    );
    if (isSure ?? false) _say('It is gone.');
  }

  Future<void> _openSheet() async {
    final color = await showStyledSheet<String>(
      context: context,
      semanticLabel: 'Color',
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
    if (color != null) _say('$color is a good choice.');
  }

  Widget _questions() => const Section(
    'Accordion',
    children: [
      StyledAccordion(
        initiallyOpen: {0},
        items: [
          StyledAccordionItem(
            'Does it need Material?',
            child: Text('No, but it also works in a Material app.'),
          ),
          StyledAccordionItem(
            'What if I only want one of them?',
            child: Text('Then only use that one. They do not need each other.'),
          ),
          StyledAccordionItem(
            'Can I draw something myself?',
            child: Text('Yes. The look "Sketch" does that.'),
          ),
        ],
      ),
    ],
  );
}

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
      const Heading('Rename this photo'),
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
