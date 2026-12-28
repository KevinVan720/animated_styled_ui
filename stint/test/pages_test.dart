import 'support/edition.dart';
import 'support/fonts.dart';
import 'support/pages.dart';

void main() => checkPages(
  app: edition,
  loadFonts: loadFonts,
  sizesUnless: const {
    '32 ("Undo")': 'a button in a toast is not as high as the toast',
    '48 ("Voice message")': 'a button beside a field is as high as the field',
  },
);
