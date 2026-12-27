import 'dart:async';

import 'package:animated_styled_ui/src/field_input.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart';

/// Asks a server for the options that fit a text, and what each of them is
/// called.
typedef OptionSearch<T extends Object> = Future<Map<T, String>> Function(
  String text,
);

/// Finds the options of a field while somebody types, for a [RawCombobox] or a
/// [RawTagInput]: the [options] and the [search] are for that.
///
/// A server is only asked after a short pause. Until it has answered, the field
/// [isSearching], and the options that were there before stay.
mixin OptionFinder<T extends Object, W extends StatefulWidget>
    on FieldInputState<W> {
  /// The options that this [field] knows from the start, and what they are
  /// called.
  Map<T, String> optionsOf(W field);

  /// How this [field] asks a server, or null.
  OptionSearch<T>? searchOf(W field);

  /// Closes the list.
  void closeList();

  /// What everything is called that a server has found until now.
  final _names = <T, String>{};

  /// What this [option] is called, or null if nobody knows that.
  String? nameOf(T option) => optionsOf(widget)[option] ?? _names[option];

  /// Keeps what somebody has called a new [option].
  void nameIt(T option, String name) => _names[option] = name;

  /// All options, if no server knows them. ui_core keeps this, so it always
  /// has the ones that the field has at the moment.
  Iterable<T> get options => _options;
  late final Iterable<T> _options = _allOptions();

  Iterable<T> _allOptions() sync* {
    yield* optionsOf(widget).keys;
  }

  /// Finds options on a server, if there is one.
  RawOptionSearch<T>? get search => searchOf(widget) == null ? null : _search;

  /// Whether the field waits for a server.
  bool get isSearching => _isSearching;
  bool _isSearching = false;

  /// What has been found for the last text, if anybody has found out.
  Map<T, String>? _found;

  /// Whether the server didn't answer the last time.
  bool get hasFailed => _hasFailed;
  bool _hasFailed = false;

  /// Whether there is nothing to see in the list yet.
  bool get isWaiting =>
      searchOf(widget) != null &&
      _found == null &&
      !_hasFailed &&
      _firstOptions.isEmpty;

  /// What an empty list says.
  String noteIn(BuildContext context) {
    final words = RawWidgetsLocalizations.of(context);
    return _isSearching && _found == null
        ? words.loadingLabel
        : words.noResultsLabel;
  }

  /// What a field with a server shows before somebody types.
  ///
  /// If there is only what has been chosen already, it is only there for its
  /// name.
  Iterable<T> get _firstOptions {
    final known = optionsOf(widget).keys;
    return known.every(isChosen) ? const [] : known;
  }

  /// Whether this [option] is chosen already.
  bool isChosen(T option);

  /// The option that somebody means who has typed all of this [text], if there
  /// is only one.
  T? optionCalled(String text) {
    if (_isSearching) return null;
    final name = text.trim().toLowerCase();
    final known = searchOf(widget) == null ? optionsOf(widget) : _found;
    final fitting = [
      for (final MapEntry(:key, :value) in (known ?? <T, String>{}).entries)
        if (value.trim().toLowerCase() == name) key,
    ];
    return fitting.length == 1 ? fitting.single : null;
  }

  Timer? _pause;
  int _searches = 0;

  Future<Iterable<T>> _search(String text) async {
    final number = ++_searches;
    _pause?.cancel();
    if (text.trim().isEmpty) {
      _found = null;
      _hasFailed = false;
      _setSearching(false);
      if (_firstOptions.isEmpty) {
        // ui_core would first take away what is in it, and then close it.
        SchedulerBinding.instance.scheduleFrameCallback((_) {
          if (mounted && number == _searches) closeList();
        });
      }
      return _firstOptions;
    }
    _setSearching(true);
    // If somebody goes on typing, nobody waits for this any more.
    final pause = Completer<void>();
    _pause = Timer(const Duration(milliseconds: 250), pause.complete);
    await pause.future;
    try {
      final found = await searchOf(widget)?.call(text) ?? <T, String>{};
      _names.addAll(found);
      if (number == _searches) {
        _found = found;
        _hasFailed = false;
      }
      return found.keys;
    } catch (_) {
      if (number == _searches) _hasFailed = true;
      rethrow;
    } finally {
      if (number == _searches) _setSearching(false);
    }
  }

  /// Doesn't wait for a server any more, because the list has closed. If it
  /// opens again, ui_core asks again.
  void stopSearching() {
    _searches++;
    _pause?.cancel();
    _setSearching(false);
  }

  void _setSearching(bool isSearching) {
    if (isSearching == _isSearching || !mounted) return;
    _isSearching = isSearching;
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _pause?.cancel();
    super.dispose();
  }
}
