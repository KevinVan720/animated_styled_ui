import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import 'expenses_page.dart';

void main() => runApp(const TravelApp());

class TravelApp extends StatelessWidget {
  const TravelApp({super.key});

  @override
  Widget build(BuildContext context) => const StyledApp(
    title: 'Travel',
    debugShowCheckedModeBanner: false,
    theme: theme,
    darkTheme: darkTheme,
    home: ExpensesPage(),
  );
}

/// The look of the whole app.
const theme = StyledThemeData(
  accentColor: Color(0xFF0F766E),
  pageColor: Color(0xFFF5F7F6),
  surfaceColor: Color(0xFFFFFFFF),
  textStyle: TextStyle(color: Color(0xFF17201F)),
  cornerRadius: 10,
);

/// Only what is different in the dark.
const darkTheme = StyledThemeData(
  accentColor: Color(0xFF5EEAD4),
  pageColor: Color(0xFF101514),
  surfaceColor: Color(0xFF1B2221),
  textStyle: TextStyle(color: Color(0xFFE7EEEC)),
);
