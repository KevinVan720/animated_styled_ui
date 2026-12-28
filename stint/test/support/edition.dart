import 'package:flutter/widgets.dart';
import 'package:stint_core/stint_core.dart';
import 'package:stint_styled/stint_styled.dart';

import 'fonts.dart';
import 'screen.dart';

/// Our edition, for the tests that all editions share.
Widget edition(StintLaunch launch, StintRepository repository) =>
    withFonts(StintStyled(launch: launch, repository: repository));

const studio = StudioTester(edition, loadFonts: loadFonts);
