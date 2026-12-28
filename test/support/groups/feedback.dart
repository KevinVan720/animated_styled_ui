import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../app.dart';
import '../group.dart';

/// Everything on a page that says how something goes.
final feedback = Group(
  onPage: {
    'progress bar': () =>
        const StyledProgressBar(value: 0.3, semanticLabel: 'Upload'),
    'progress ring': () =>
        const StyledProgressRing(value: 0.3, semanticLabel: 'Upload'),
    'progress ring with a text': () => const StyledProgressRing(
      value: 0.75,
      semanticLabel: 'Upload',
      style: Style(width: 64, height: 64),
      child: Text('75%'),
    ),
    'meter': () => StyledMeter(
      value: 72,
      max: 100,
      high: 60,
      labelText: 'Storage',
      valueFormat: const RawChartValueFormat(suffix: ' of 100 GB'),
    ),
    'meter without a text': () => const StyledMeter(
      value: 0.1,
      low: 0.2,
      high: 0.5,
      optimum: 1,
      semanticLabel: 'Battery',
    ),
    'meter with parts': () => Keeper(
      false,
      builder: (isLess, onChanged) => Column(
        spacing: 12,
        children: [
          StyledMeter.parts(
            [
              RawMeterPart('Photos', isLess ? 20 : 120),
              const RawMeterPart('Videos', 60),
              const RawMeterPart('Music', 20),
            ],
            total: 256,
            freeLabel: 'Free',
            labelText: 'Storage',
            valueFormat: const RawChartValueFormat(suffix: ' GB'),
          ),
          StyledButton.secondary(
            onPressed: () => onChanged(!isLess),
            child: const Text('Clean up'),
          ),
        ],
      ),
    ),
    'meter with parts, without a legend': () => const StyledMeter.parts(
      [RawMeterPart('Mine', 3), RawMeterPart('Yours', 5)],
      legend: false,
      semanticLabel: 'Votes',
    ),
    'banner': () => StyledBanner(
      tone: StyledTone.warning,
      title: 'Offline',
      message: 'Your changes are saved later',
      actions: [
        StyledButton.secondary(onPressed: () {}, child: const Text('Retry')),
      ],
      onDismissed: () {},
    ),
    'banner with a message': () =>
        const StyledBanner(message: 'Everything is saved'),
    // Otherwise, they would never come to rest.
    'skeleton': () => const RawMotionScope(
      mode: RawMotionMode.reduced,
      child: StyledSkeleton(lines: 3),
    ),
    'skeleton of a photo': () => const RawMotionScope(
      mode: RawMotionMode.reduced,
      child: StyledSkeleton(width: 72, height: 48),
    ),
    'status view': () => Keeper(
      true,
      builder: (hasFailed, onChanged) => hasFailed
          ? StyledStatusView.error(
              title: 'No photos',
              message: 'Are you online?',
              onRetry: () => onChanged(false),
            )
          : StyledStatusView.content(
              child: StyledButton.secondary(
                onPressed: () => onChanged(true),
                child: const Text('Load again'),
              ),
            ),
    ),
    'status view with an icon': () => const StyledStatusView(
      icon: StyledGlyph(RawGlyph.conceal),
      title: 'Nothing for you',
    ),
  },
  parts: const {
    'progressBar': ThemePart(
      'progress bar',
      kind: PartKind.track,
      usual: Style(height: 6),
      least: Size(0, 20),
    ),
    'progressFill': ThemePart('progress bar', kind: PartKind.fill),
    'progressRing': ThemePart(
      'progress ring',
      kind: PartKind.mark,
      usual: Style(width: 40, height: 40),
    ),
    'progressRingFill': ThemePart('progress ring', kind: PartKind.color),
    'meter': ThemePart(
      'meter',
      kind: PartKind.track,
      usual: Style(height: 6),
      least: Size(0, 20),
    ),
    'meterFill': ThemePart('meter', kind: PartKind.fill),
    // The space around the texts is a part of what they are in.
    'banner': ThemePart(
      'banner',
      texts: ['Offline', 'Your changes are saved later'],
      hasMargin: true,
    ),
    'bannerTitle': ThemePart('banner', kind: PartKind.text, texts: ['Offline']),
    'skeleton': ThemePart('skeleton', kind: PartKind.fill),
  },
  moves: {
    'status view': (tapOn('Try again'), tapOn('Load again')),
    'meter with parts': (tapOn('Clean up'), tapOn('Clean up')),
  },
  size: const Size(300, 260),
);
