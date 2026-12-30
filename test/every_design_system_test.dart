@TestOn('vm')
library;

import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_core_test/action_sheet.dart';
import 'package:ui_core_test/avatar_group.dart';
import 'package:ui_core_test/figures.dart';
import 'package:ui_core_test/hint.dart';
import 'package:ui_core_test/key_signs.dart';
import 'package:ui_core_test/page_keyboard.dart';
import 'package:ui_core_test/page_time.dart';
import 'package:ui_core_test/panel_theme.dart';
import 'package:ui_core_test/status_bar.dart';
import 'package:ui_core_test/swipe_back.dart';
import 'package:ui_core_test/tooltip.dart';

import 'support/fonts.dart';

/// An app that knows all languages.
Widget _app(
  Widget child, {
  Brightness brightness = Brightness.light,
  Locale? locale,
}) => StyledApp(
  debugShowCheckedModeBanner: false,
  brightness: brightness,
  locale: locale,
  supportedLocales: RawWidgetsLocalizations.supportedLocales,
  home: DefaultTextStyle.merge(
    style: const TextStyle(fontFamily: 'Roboto'),
    child: child,
  ),
);

const _places = [
  StyledDestination(icon: SizedBox.square(dimension: 20), label: 'Books'),
  StyledDestination(icon: SizedBox.square(dimension: 20), label: 'Settings'),
];

const _field = StyledTextField(labelText: 'Comment');

/// What ui_core_test wants from every design system, except for the parts of a
/// chat, which have a test of their own.
void main() {
  group('Figures', () {
    const days = ['Mon', 'Tue', 'Wed'];
    const photos = [1.0, 3.0, 2.0];
    testFigures(
      app: _app,
      loadFonts: loadFonts,
      parts: {
        'code': () => const StyledOtpField(labelText: 'Code'),
        'avatar group': () => StyledAvatarGroup(
          max: 3,
          avatars: [
            for (final name in [
              'Ana Diaz',
              'Ben Lund',
              'Cleo Maas',
              'Dov Reed',
            ])
              StyledAvatar(name: name),
          ],
        ),
        'badge': () => const StyledBadge(count: 12, child: Text('Mail')),
        'many in a badge': () =>
            const StyledBadge(count: 1200, child: Text('Mail')),
        'counter': () => const StyledCounter(1284),
        'meter': () => const StyledMeter(value: 0.4, labelText: 'Storage'),
        'gauge': () => const StyledGauge(value: 0.4, labelText: 'Storage'),
        'pages': () =>
            StyledPagination(page: 2, pageCount: 12, onPageChanged: (_) {}),
        'steps': () => const StyledStepProgress(
          currentStep: 1,
          steps: [
            StyledStep(label: 'Plan'),
            StyledStep(label: 'Build'),
            StyledStep(label: 'Ship'),
          ],
        ),
        'slider': () => StyledSlider(value: 0.4, onChanged: (_) {}),
        'range slider': () => StyledRangeSlider(
          values: const RawRangeValues(0.2, 0.6),
          onChanged: (_) {},
        ),
        'rating': () => StyledRating(value: 3, onChanged: (_) {}),
        'number field': () =>
            StyledNumberField(value: 12, min: 0, max: 99, onChanged: (_) {}),
        'dial': () => StyledDialPicker(value: 40, onChanged: (_) {}),
        'ruler': () =>
            StyledRulerPicker(value: 40, min: 0, max: 100, onChanged: (_) {}),
        'calendar': () =>
            StyledCalendar(value: DateTime(2026, 6, 20), onChanged: (_) {}),
        'date': () =>
            StyledDatePicker(value: DateTime(2026, 6, 20), onChanged: (_) {}),
        'time': () => StyledTimePicker(
          value: const RawTimeOfDay(hour: 9, minute: 45),
          onChanged: (_) {},
        ),
        'files': () => StyledFileUpload(
          labelText: 'Files',
          buttonLabel: 'Choose',
          onPressed: () {},
          files: const [
            StyledUploadFile(name: 'notes.txt', bytes: 2400000),
            StyledUploadFile(name: 'song.mp', bytes: 2400000, progress: 0.4),
          ],
        ),
        'voice message': () => StyledSoundBars(
          levels: const [0.2, 0.5, 0.9, 0.4],
          position: const Duration(seconds: 12),
          duration: const Duration(seconds: 75),
          onSeek: (_) {},
        ),
        'table': () => StyledDataTable<String>(
          rows: const ['Photos', 'Music', 'Books'],
          pageSize: 2,
          columns: [StyledDataColumn(label: 'Name', textOf: (row) => row)],
        ),
        'bar chart': () => const StyledBarChart(
          series: [StyledChartSeries(label: 'Photos', values: photos)],
          labels: days,
          semanticLabel: 'Storage',
        ),
        'line chart': () => const StyledLineChart(
          series: [StyledChartSeries(label: 'Photos', values: photos)],
          labels: days,
          semanticLabel: 'Storage',
        ),
        'area chart': () => const StyledAreaChart(
          series: [StyledChartSeries(label: 'Photos', values: photos)],
          labels: days,
          semanticLabel: 'Storage',
        ),
        'scatter chart': () => const StyledScatterChart(
          series: [
            StyledScatterSeries(
              label: 'Photos',
              points: [
                StyledChartPoint(0, 1),
                StyledChartPoint(1, 3),
                StyledChartPoint(2, 2),
              ],
            ),
          ],
          semanticLabel: 'Storage',
        ),
        'pie chart': () => const StyledPieChart(
          slices: [
            StyledPieSlice(label: 'Photos', value: 40),
            StyledPieSlice(label: 'Music', value: 25),
          ],
          semanticLabel: 'Storage',
        ),
        'heatmap': () => const StyledHeatmap(
          values: [
            [1, 2],
            [3, 4],
          ],
          rowLabels: ['Mon', 'Tue'],
          columnLabels: ['Early', 'Late'],
          semanticLabel: 'Storage',
        ),
      },
    );
  });

  group('A keyboard', () {
    testPageKeyboard(
      app: _app,
      page: (body) => StyledScaffold(body: body),
      overTabBar: (body) => StyledAppShell(
        destinations: _places,
        selectedIndex: 0,
        onDestinationSelected: (_) {},
        body: StyledScaffold(body: body),
      ),
      field: _field,
      footerPage: (body, footer) => StyledScaffold(
        body: SingleChildScrollView(child: body),
        footer: footer,
      ),
    );
    testSheetKeyboard(
      app: _app,
      open: (context, builder) => showStyledBottomSheet<void>(
        context: context,
        title: 'New task',
        builder: builder,
      ),
      field: _field,
    );
  });

  group('A swipe back', () {
    testSwipeBack(
      app: ({navigatorKey, builder, home}) =>
          StyledApp(navigatorKey: navigatorKey, builder: builder, home: home),
      route: (builder) => StyledPageRoute<void>(builder: builder),
    );
  });

  group('Somebody who wants less motion', () {
    testPageTime(
      app: ({navigatorKey, builder, home}) => StyledApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        builder: builder,
        home: home,
      ),
      route: (builder) => StyledPageRoute<void>(builder: builder),
    );
  });

  group('A text field', () {
    testHint(
      app: _app,
      field: (hint, minLines, maxLines) => StyledTextField(
        hintText: hint,
        minLines: minLines,
        maxLines: maxLines,
      ),
    );
  });

  group('Keys', () {
    testKeySigns(
      app: (home) => StyledApp(home: home),
      ownTypeface: (home) => StyledApp(
        theme: const StyledThemeData(textStyle: TextStyle(fontFamily: 'Mine')),
        home: home,
      ),
      parts: () => const [
        StyledKbd('⌘'),
        StyledKbd.shortcut(
          SingleActivator(LogicalKeyboardKey.keyS, meta: true),
        ),
      ],
    );
  });

  group('What is open', () {
    testPanelTheme(
      app: (brightness, home) => StyledApp(brightness: brightness, home: home),
      // The color of a page and of its texts are for a page.
      theme: (brightness, child) => StyledTheme(
        data: switch (brightness) {
          Brightness.light => const StyledThemeData(
            pageColor: Color(0xFFFFFFFF),
            textStyle: TextStyle(color: Color(0xFF1B1B1F)),
          ),
          Brightness.dark => const StyledThemeData(
            pageColor: Color(0xFF121214),
            textStyle: TextStyle(color: Color(0xFFF2F2F5)),
          ),
        },
        child: StyledScaffold(body: child),
      ),
      card: (child) => StyledCard(child: child),
      panels: {
        'a sheet': (context, words) => showStyledBottomSheet<void>(
          context: context,
          title: 'New task',
          builder: (context) => Text(words),
        ),
        'a side sheet': (context, words) => showStyledSideSheet<void>(
          context: context,
          title: 'New task',
          builder: (context) => Text(words),
        ),
        'an action sheet': (context, words) => showStyledActionSheet<void>(
          context: context,
          title: 'New task',
          actions: [StyledAlertAction(label: words)],
        ),
        'a dialog': (context, words) => showStyledDialog<void>(
          context: context,
          title: 'New task',
          builder: (context) => Text(words),
        ),
        'an alert': (context, words) => showStyledAlert<void>(
          context: context,
          title: 'New task',
          message: words,
          actions: const [StyledAlertAction(label: 'OK')],
        ),
        'a command palette': (context, words) => showStyledCommandPalette(
          context: context,
          commands: [StyledCommand(label: words, onPressed: () {})],
        ),
      },
      controls: {
        'a select': (words) => StyledSelect<String>(
          options: {'a': 'Rename', 'b': words},
          value: 'a',
          onChanged: (_) {},
        ),
        'a menu': (words) => StyledMenuButton(
          items: [
            StyledMenuItem(label: 'Rename', onPressed: () {}),
            StyledMenuItem(label: words, onPressed: () {}),
          ],
          child: const Text('More'),
        ),
        'a popover': (words) => StyledPopover(
          builder: (context, close) => Text(words),
          child: const Text('More'),
        ),
      },
    );
  });

  group('An action sheet', () {
    testActionSheet(
      app: _app,
      open: (context, rows) => showStyledActionSheet<void>(
        context: context,
        title: 'Move to',
        cancelLabel: 'Cancel',
        actions: [for (final row in rows) StyledAlertAction(label: row)],
      ),
    );
  });

  group('A tooltip', () {
    testTooltip(
      app: _app,
      tooltip: (message, child) =>
          StyledTooltip(message: message, child: child),
      iconButton: (name) => StyledIconButton(
        icon: const SizedBox.square(dimension: 20),
        semanticLabel: name,
        onPressed: () {},
      ),
    );
  });

  group('An avatar group', () {
    setUpAll(loadFonts);
    testAvatarGroup(
      app: _app,
      group: (people, size) => StyledAvatarGroup(
        max: people.length - 2,
        avatars: [
          for (final person in people)
            StyledAvatar(name: person.name, size: size),
        ],
      ),
    );
  });

  group('A status bar', () {
    testStatusBar(
      app: (brightness, home) => StyledApp(brightness: brightness, home: home),
      pages: {
        'a page with an app bar': (context) => const StyledScaffold(
          appBar: StyledAppBar(title: 'Today'),
          body: SizedBox(height: 200),
        ),
      },
    );
  });
}
