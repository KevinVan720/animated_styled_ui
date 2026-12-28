import 'package:animated_styled_ui/animated_styled_ui.dart';
import 'package:flutter/widgets.dart';

import '../section.dart';
import 'demo.dart';

final feedbackDemos = [
  Demo(
    'Progress bar',
    'How far something is, or only that it goes on.',
    (context) => Kept(
      0.4,
      builder: (done, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledProgressBar(value: done, semanticLabel: 'Download'),
          const StyledProgressBar(value: null, semanticLabel: 'Search'),
          StyledButton.secondary(
            onPressed: () => onChanged(done >= 1 ? 0 : done + 0.2),
            child: const Text('More'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Progress ring',
    'The same where there is less space.',
    (context) => const Items([
      StyledProgressRing(semanticLabel: 'Search'),
      StyledProgressRing(
        value: 0.7,
        semanticLabel: 'Storage',
        style: Style(width: 72, height: 72),
        child: Text('70%'),
      ),
    ]),
  ),
  Demo(
    'Meter',
    'How much of something is in use, and whether that is still good.',
    (context) => Kept(
      62.0,
      builder: (used, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledMeter(
            value: used,
            max: 100,
            low: 70,
            high: 90,
            optimum: 0,
            labelText: 'Storage',
            valueFormat: const RawChartValueFormat(suffix: ' of 100 GB'),
          ),
          StyledButton.secondary(
            onPressed: () => onChanged(used > 90 ? 62 : used + 15),
            child: const Text('Take a video'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Meter with parts',
    'What takes up all the space.',
    (context) => Kept(
      48.0,
      builder: (photos, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledMeter.parts(
            [
              RawMeterPart('Photos', photos),
              const RawMeterPart('Apps', 31),
              const RawMeterPart('Music', 9),
            ],
            total: 128,
            freeLabel: 'Free',
            labelText: 'Storage',
            valueFormat: const RawChartValueFormat(suffix: ' GB'),
          ),
          StyledButton.secondary(
            onPressed: () => onChanged(photos > 20 ? 6 : 48),
            child: Text(photos > 20 ? 'Delete old photos' : 'Bring them back'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Banner',
    'A message in the page that stays while it matters.',
    (context) => Kept(
      true,
      builder: (isOffline, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          StyledBanner(
            tone: isOffline ? StyledTone.warning : StyledTone.success,
            title: isOffline ? 'You are offline' : 'You are back',
            message: isOffline
                ? 'Your changes are saved as soon as you are back.'
                : 'All of your changes are saved.',
            actions: [
              if (isOffline)
                StyledButton.secondary(
                  onPressed: () => onChanged(false),
                  child: const Text('Retry'),
                ),
            ],
          ),
          Kept(
            true,
            builder: (isShown, onChanged) => StyledBanner(
              isShown: isShown,
              message: 'Your trial ends on Friday.',
              onDismissed: () => onChanged(false),
            ),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Skeleton',
    'What is there until something has loaded.',
    (context) => Kept(
      false,
      builder: (isLoaded, onChanged) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          StyledSkeleton(
            lines: 3,
            semanticLabel: 'Loading the book',
            child: isLoaded
                ? const Text(
                    'A lighthouse keeper finds a letter that was written a '
                    'hundred years ago. It is addressed to her.',
                  )
                : null,
          ),
          StyledButton.secondary(
            onPressed: () => onChanged(!isLoaded),
            child: Text(isLoaded ? 'Load again' : 'Load'),
          ),
        ],
      ),
    ),
  ),
  Demo(
    'Status view',
    'Says that something loads, or that it has failed.',
    (context) => Kept(
      _Loading.hasFailed,
      builder: (loading, onChanged) => switch (loading) {
        _Loading.hasFailed => StyledStatusView.error(
          title: 'The files could not be loaded',
          message: 'Are you online?',
          onRetry: () async {
            onChanged(_Loading.goesOn);
            await Future<void>.delayed(const Duration(seconds: 2));
            if (context.mounted) onChanged(_Loading.isDone);
          },
        ),
        _Loading.goesOn => const StyledStatusView.loading(),
        _Loading.isDone => StyledStatusView.content(
          child: StyledListSection(
            children: [
              const StyledListTile(
                title: Text('Plan for the garden'),
                subtitle: Text('Yesterday'),
              ),
              StyledListTile(
                title: const Text('Start again'),
                onPressed: () => onChanged(_Loading.hasFailed),
              ),
            ],
          ),
        ),
      },
    ),
  ),
];

enum _Loading { hasFailed, goesOn, isDone }
