import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'gallery/actions.dart';
import 'gallery/charts.dart';
import 'gallery/chats.dart';
import 'gallery/containers.dart';
import 'gallery/dates.dart';
import 'gallery/demo.dart';
import 'gallery/feedback.dart';
import 'gallery/fields.dart';
import 'gallery/lists.dart';
import 'gallery/marks.dart';
import 'gallery/navigation.dart';
import 'gallery/overlays.dart';
import 'gallery/pickers.dart';
import 'gallery/texts.dart';
import 'section.dart';

/// Every component, by group.
final gallery = {
  'Actions': actionDemos,
  'Marks': markDemos,
  'Fields': fieldDemos,
  'Dates': dateDemos,
  'Pickers': pickerDemos,
  'Navigation': navigationDemos,
  'Containers': containerDemos,
  'Lists': listDemos,
  'Overlays': overlayDemos,
  'Feedback': feedbackDemos,
  'Texts': textDemos,
  'Chats': chatDemos,
  'Charts': chartDemos,
}..removeWhere((name, demos) => demos.isEmpty);

/// Shows one group of components after the other.
class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key});

  @override
  State<ComponentsPage> createState() => _ComponentsPageState();
}

class _ComponentsPageState extends State<ComponentsPage> {
  int _group = 0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: StyledTabBar(
          isScrollable: true,
          tabs: [for (final name in gallery.keys) StyledTab(label: name)],
          selectedIndex: _group,
          onChanged: (group) => setState(() => _group = group),
          semanticLabel: 'Groups',
        ),
      ),
      Expanded(
        child: _Demos(
          key: ValueKey(_group),
          demos: gallery.values.elementAt(_group),
        ),
      ),
    ],
  );
}

class _Demos extends StatelessWidget {
  const _Demos({super.key, required this.demos});

  final List<Demo> demos;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = (constraints.maxWidth / 400).floor().clamp(1, 3);
      return SingleChildScrollView(
        // So everything can be scrolled to a place above the keyboard.
        padding: const EdgeInsets.all(20).add(MediaQuery.viewInsetsOf(context)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 40,
          children: [
            for (var column = 0; column < columns; column++)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = column; i < demos.length; i += columns)
                      Section(
                        demos[i].name,
                        about: demos[i].about,
                        // It is as wide as it wants to be, up to the column.
                        children: [Builder(builder: demos[i].builder)],
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}
