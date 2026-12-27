import 'package:flutter/widgets.dart';

/// Whether the app still has what is at this [context], but nobody can see it,
/// for example because it belongs to another tab.
bool isHidden(BuildContext context) =>
    !TickerMode.valuesOf(context).enabled || !Visibility.of(context);

/// Whether somebody can use what is at this [context].
///
/// Then it isn't hidden, and no page and no dialog is in front of it, also not
/// in front of a page that its own pages are in.
bool isInFront(BuildContext context) {
  if (isHidden(context)) return false;
  for (BuildContext? place = context; place != null;) {
    if (ModalRoute.isCurrentOf(place) == false) return false;
    place = place.findAncestorStateOfType<NavigatorState>()?.context;
  }
  return true;
}
