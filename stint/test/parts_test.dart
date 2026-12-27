import 'package:stint_styled/stint_styled.dart';

import 'support/fonts.dart';
import 'support/parts.dart';

/// Everything that each Stint app has to be able to do.
void main() => checkParts(
  loadFonts: loadFonts,
  app: (launch, repository) =>
      withFonts(StintStyled(launch: launch, repository: repository)),
);
