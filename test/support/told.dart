import 'dart:typed_data' show Float64List;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a screen reader has been told about the page: all that Flutter has sent
/// about each node, by its id. If a test asks Flutter for the nodes, that sorts
/// them again, so it can't see what is wrong there.
final told = <int, Map<Symbol, dynamic>>{};

/// Flutter gives this everything that it tells a screen reader.
class _Listener implements SemanticsUpdateBuilder {
  final _builder = SemanticsUpdateBuilder();

  // This way, it can listen to every version of Flutter.
  @override
  dynamic noSuchMethod(Invocation call) {
    final sent = call.namedArguments;
    switch (call.memberName) {
      case #updateNode:
        told[sent[#id] as int] = Map.of(sent);
        return Function.apply(_builder.updateNode, const [], sent);
      case #updateCustomAction:
        return Function.apply(_builder.updateCustomAction, const [], sent);
      case _:
        return _builder.build();
    }
  }
}

/// The binding of a test that looks at what a screen reader has been [told].
class ToldBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  SemanticsUpdateBuilder createSemanticsUpdateBuilder() => _Listener();
}

/// Something on the page: its names and states, and where it is.
typedef ToldStop = (String name, Rect place);

/// Everything that a screen reader knows, in its order.
List<ToldStop> toldStops() {
  final all = <ToldStop>[];
  void visit(int id, Matrix4 around) {
    final node = told[id]!;
    final transform = around.multiplied(
      Matrix4.fromFloat64List(node[#transform] as Float64List),
    );
    final name = [
      for (final part in [#label, #value, #hint, #tooltip, #actions])
        node[part],
      ...(node[#flags] as SemanticsFlags).toStrings(),
    ].join(' ');
    all.add((name, MatrixUtils.transformRect(transform, node[#rect] as Rect)));
    for (final child in node[#childrenInTraversalOrder] as List<int>) {
      visit(child, transform);
    }
  }

  visit(0, Matrix4.identity());
  return all;
}

/// The labels of all that a screen reader can go to, in its order.
List<String> toldLabels() => [
  for (final id in _idsFrom(0))
    if (told[id]![#label] case final String label when label != '') label,
];

Iterable<int> _idsFrom(int id) sync* {
  yield id;
  for (final child in told[id]![#childrenInTraversalOrder] as List<int>) {
    yield* _idsFrom(child);
  }
}
