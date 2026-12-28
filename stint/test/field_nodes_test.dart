import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stint_core/stint_core.dart';

import 'support/edition.dart';

/// On the web with a screen reader, Flutter has an element of the page for each
/// node. If a node gets another parent, its element moves, and a browser takes
/// the focus from a field that moves. So a tap that opens the list of a field
/// must not add or remove a node above the field.
void main() {
  const words = StintWords();
  for (final width in const [390.0, 1440.0]) {
    for (final label in [words.project, words.assignee]) {
      testWidgets('A tap on $label keeps the nodes above it at $width', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await studio.open(tester, 'page=detail', width: width, height: 900);
        final before = _nodesTo(label);
        if (before == null) {
          markTestSkipped('$label is no text field');
          semantics.dispose();
          return;
        }
        await tester.tapAt(_middleOf(before));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final after = _nodesTo(label)!;
        expect(
          after.last.getSemanticsData().flagsCollection.isFocused,
          Tristate.isTrue,
        );
        expect(
          [for (final node in after) node.id],
          [for (final node in before) node.id],
        );
        semantics.dispose();
      });
    }
  }
}

/// The nodes from the root to the text field with this [label].
List<SemanticsNode>? _nodesTo(String label) {
  final view = RendererBinding.instance.renderViews.first;
  List<SemanticsNode>? found;
  bool look(SemanticsNode node, List<SemanticsNode> above) {
    final here = [...above, node];
    final data = node.getSemanticsData();
    if (data.label == label && data.flagsCollection.isTextField) {
      found = here;
      return false;
    }
    var goesOn = true;
    node.visitChildren((child) => goesOn = goesOn && look(child, here));
    return goesOn;
  }

  look(view.owner!.semanticsOwner!.rootSemanticsNode!, const []);
  return found;
}

Offset _middleOf(List<SemanticsNode> nodes) {
  final all = Matrix4.identity();
  for (final node in nodes) {
    if (node.transform case final transform?) all.multiply(transform);
  }
  return MatrixUtils.transformRect(all, nodes.last.rect).center;
}
