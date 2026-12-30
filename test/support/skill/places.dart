import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'app_page.dart';
import 'expenses_page.dart';
import 'invite_form.dart';
import 'lucide_icons.dart';
import 'moving.dart';

class HomeFrame extends StatefulWidget {
  const HomeFrame({super.key});

  @override
  State<HomeFrame> createState() => _HomeFrameState();
}

class _HomeFrameState extends State<HomeFrame> {
  int part = 0;

  @override
  Widget build(BuildContext context) => StyledAppShell.branches(
    destinations: const [
      StyledDestination(icon: Icon(LucideIcons.wallet), label: 'Expenses'),
      StyledDestination(icon: Icon(LucideIcons.mapPin), label: 'Places'),
    ],
    selectedIndex: part,
    onDestinationSelected: (part) => setState(() => this.part = part),
    branches: [
      (context) => const ExpensesPage(),
      (context) => const PlacesPage(),
    ],
  );
}

class PlacesPage extends StatefulWidget {
  const PlacesPage({super.key});

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  static const places = ['Museum of tiles', 'The old harbor', 'A garden'];

  final favorites = <String>{'The old harbor'};

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Places',
    maxWidth: 640,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Row(
          spacing: 10,
          children: [
            StyledContainer(
              style: Style(
                width: 20,
                height: 20,
                color: StyledTheme.of(context).accentColor,
                shape: leaf,
              ),
            ),
            const Expanded(child: Heading('Where we want to go')),
          ],
        ),
        const QuietText('Tap a place to keep it at the top of your list.'),
        for (final place in places)
          Revealed(
            child: StyledCard(
              onPressed: () => setState(() {
                if (!favorites.remove(place)) favorites.add(place);
              }),
              selected: favorites.contains(place),
              child: Row(
                spacing: 12,
                children: [
                  FavoriteMark(isOn: favorites.contains(place)),
                  Expanded(child: Text(place)),
                ],
              ),
            ),
          ),
        const CodeForm(),
        const Heading('Who comes along'),
        InviteForm(
          invite: (email, role) async {
            await Future<void>.delayed(const Duration(seconds: 1));
            return email == 'taken@example.com'
                ? 'They are already here.'
                : null;
          },
        ),
      ],
    ),
  );
}
