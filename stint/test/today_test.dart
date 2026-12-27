import 'package:stint_core/stint_core.dart';
import 'package:stint_styled/stint_styled.dart';

import 'support/fonts.dart';
import 'support/today_alignment.dart';

/// What belongs together on the first page starts and ends at the same line.
void main() => checkTodayAlignment(
  hero: TodayHero.centredStrip,
  weekChart: true,
  loadFonts: loadFonts,
  // The test only sees what covers something. Some looks have buttons that let
  // the page through, but this one doesn't.
  app: (launch, repository) => withFonts(
    StintStyled(
      launch: StintLaunch(language: launch.language, preset: 'print'),
      repository: repository,
    ),
  ),
);
