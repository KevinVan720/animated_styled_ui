import 'package:flutter/rendering.dart';

/// Keeps something in its place that follows a part of a button, such as a hint
/// beside an icon, or the value of a slider.
///
/// Flutter only lets it follow something that is drawn before it. While a popup
/// draws the button, that is in front of everything else. So an empty place in
/// the page stands in for each part that something can follow.
class Leaders {
  final _standIns = <LeaderLayer>[];

  /// What has followed the parts of the button, and what they have got instead.
  final _links = <LeaderLayer, (LayerLink before, LayerLink nothing)>{};

  /// Has to be called when the page draws the [button] no more.
  void stay(RenderObject button, PaintingContext context, Offset offset) {
    final leaders = <RenderLeaderLayer>[], inside = <LayerLink>{};
    void visit(RenderObject node) => node.visitChildren((child) {
      if (node != button && !node.paintsChild(child)) return;
      if (child is RenderLeaderLayer) leaders.add(child);
      if (child is RenderFollowerLayer) inside.add(child.link);
      visit(child);
    });
    visit(button);
    _standIns.clear();
    for (final leader in leaders) {
      if (inside.contains(leader.link)) continue;
      context.pushTransform(true, offset, leader.getTransformTo(button), (
        context,
        offset,
      ) {
        final standIn = LeaderLayer(link: leader.link, offset: offset);
        _standIns.add(standIn);
        context.addLayer(standIn);
      });
    }
  }

  /// Has to be called when a popup has [drawn] the button, and also when it has
  /// stopped doing that. A part with its own layer can still have drawn itself
  /// just before.
  void leave(List<Layer> drawn) {
    final leaders = <LeaderLayer>[], inside = <LayerLink>{};
    void visit(Layer layer) {
      if (layer is LeaderLayer) leaders.add(layer);
      if (layer is FollowerLayer) inside.add(layer.link);
      if (layer is! ContainerLayer) return;
      for (var one = layer.firstChild; one != null; one = one.nextSibling) {
        visit(one);
      }
    }

    drawn.forEach(visit);
    for (final leader in leaders) {
      final link = leader.link;
      if (inside.contains(link) || _links[leader]?.$2 == link) continue;
      final nothing = LayerLink();
      _links[leader] = (link, nothing);
      leader.link = nothing;
    }
    // A link only knows the last one that it has got.
    for (final standIn in _standIns) {
      final link = standIn.link;
      standIn
        ..link = LayerLink()
        ..link = link;
    }
  }

  /// Has to be called when the page has drawn the button again. If a part of it
  /// has its own layer, nobody has drawn that again.
  void comeBack() {
    for (final MapEntry(key: leader, value: (before, nothing))
        in _links.entries) {
      if (leader.link == nothing) leader.link = before;
    }
    _links.clear();
    _standIns.clear();
  }
}
