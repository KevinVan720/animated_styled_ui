@TestOn('vm')
library;

import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show MouseTracker;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app.dart';
import 'support/components.dart';

/// Lets Dart clean up its memory.
Future<void> cleanUp() async {
  final start = reachabilityBarrier, garbage = <List<int>>[];
  while (reachabilityBarrier < start + 2) {
    garbage.add(List.generate(30000, (n) => n));
    if (garbage.length > 100) garbage.removeAt(0);
    await Future<void>.delayed(Duration.zero);
  }
}

/// Everything that has a state now, except for [others], by its hash code. It
/// is a function of its own because a variable of the test would hold on to the
/// last one.
Map<int, (String, WeakReference<State>)> statesIn(
  WidgetTester tester, {
  Set<int> others = const {},
}) => {
  for (final element in tester.allElements)
    if (element case StatefulElement(:final state, :final widget))
      if (!others.contains(identityHashCode(state)))
        identityHashCode(state): (
          '${widget.runtimeType}',
          WeakReference(state),
        ),
};

/// From now on, writes down everything that is created and that nobody has
/// disposed of yet, such as a focus node or a controller. Flutter itself takes
/// care of what is in the tree.
Map<Object, String> watchObjects() {
  final alive = Map<Object, String>.identity();
  void listen(ObjectEvent event) {
    switch (event) {
      case ObjectCreated(object: Element() || State() || RenderObject()):
      case ObjectCreated(className: 'Picture' || 'Layer'):
      // These are there as long as the test.
      case ObjectCreated(object: RestorationManager() || RestorationBucket()):
      case ObjectCreated(object: MouseTracker()):
        break;
      case ObjectCreated(:final object):
        alive[object] = '${object.runtimeType}';
      case ObjectDisposed(:final object):
        alive.remove(object);
    }
  }

  FlutterMemoryAllocations.instance.addListener(listen);
  addTearDown(() => FlutterMemoryAllocations.instance.removeListener(listen));
  return alive;
}

/// Shows something several times, and expects that nothing of it stays in the
/// memory, such as a listener that it has forgotten. Flutter itself holds on
/// to the last one for a while.
Future<void> expectNoRest(
  WidgetTester tester,
  Widget Function() build, [
  Opening? opening,
]) async {
  await tester.pumpWidget(app(const SizedBox()));
  final ofApp = {...statesIn(tester).keys}, alive = watchObjects();
  final all = <(String, WeakReference<State>)>[];
  for (var i = 0; i < 3; i++) {
    await tester.pumpWidget(
      app(KeyedSubtree(key: ValueKey(i), child: build())),
    );
    await opening?.open(tester);
    await tester.pump(const Duration(milliseconds: 50));
    if (i < 2) all.addAll(statesIn(tester, others: ofApp).values);
    if (opening != null) {
      await opening.close(tester);
      await tester.pumpAndSettle();
    }
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  // Flutter's own text field needs the second time.
  await tester.runAsync(cleanUp);
  await tester.runAsync(cleanUp);
  expect(all, isNotEmpty);
  expect([
    for (final (name, state) in all)
      if (state.target != null) name,
  ], isEmpty);
  expect(alive.values, isEmpty, reason: 'Nobody has disposed of this.');
}

void main() {
  for (final MapEntry(key: name, value: build) in components.entries) {
    testWidgets(
      'Nothing holds on to a $name that has gone away',
      (tester) => expectNoRest(tester, build),
    );
  }
  for (final MapEntry(key: name, value: opening) in inFront.entries) {
    testWidgets(
      'Nothing holds on to a $name that has been closed',
      (tester) => expectNoRest(tester, () => pageFor(opening), opening),
    );
  }
}
