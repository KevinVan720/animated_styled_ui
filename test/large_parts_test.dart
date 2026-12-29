import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:ui_core_test/large_parts.dart';

import 'support/fonts.dart';

/// The large parts behave as in every other design system.
void main() {
  // There are no real letters in a browser, but others that are twice as wide.
  // So where words have to fit, they are smaller there.
  const words = kIsWeb ? Style(textStyle: TextStyle(fontSize: 8)) : null;
  testLargeParts(
    LargeParts(
      app: (child, {required brightness, required locale}) => StyledApp(
        brightness: brightness,
        locale: locale,
        supportedLocales: RawWidgetsLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        home: DefaultTextStyle.merge(
          style: const TextStyle(fontFamily: 'Roboto'),
          child: child,
        ),
      ),
      slideToConfirm: (label, onConfirm) => StyledSlideToConfirm(
        label: label,
        onConfirm: onConfirm,
        style: words,
      ),
      // The padding of the track is around what is filled, too.
      slideFillInset: 4,
      holdToConfirm: (label, onConfirm) =>
          StyledHoldToConfirm(label: label, onConfirm: onConfirm),
      thumbnail: (images, index) =>
          StyledThumbnail(images: images, index: index),
      board: (columns, onMove, canMove, itemBuilder) => StyledBoard<String>(
        columns: columns,
        labelOf: (item) => item,
        itemBuilder: itemBuilder,
        onMove: onMove,
        canMove: canMove,
        headerStyle: words,
      ),
      mentions: (triggers, child) =>
          StyledMentions(triggers: triggers, child: child),
      textField: (label, controller, suggestion) => StyledTextField(
        labelText: label,
        controller: controller,
        suggestion: suggestion,
      ),
      textArea: (label, controller, suggestion) => StyledTextField(
        labelText: label,
        controller: controller,
        suggestion: suggestion,
        minLines: 3,
        maxLines: null,
      ),
      meter: (parts, total, freeLabel, format, onActivePartChanged) =>
          StyledMeter.parts(
            parts,
            total: total,
            freeLabel: freeLabel,
            labelText: 'Storage',
            valueFormat: RawChartValueFormat.custom(
              (value, _, _) => format(value),
            ),
            onActivePartChanged: onActivePartChanged,
          ),
    ),
    loadFonts: loadFonts,
  );
}
