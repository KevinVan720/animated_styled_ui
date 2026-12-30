# Tree

## `StyledTree`

Items in branches that open and close, such as folders with their files.

```dart
StyledTree<Folder>(
  roots: folders,
  childrenOf: (folder) => folder.folders,
  labelOf: (folder) => folder.name,
  iconOf: (folder) => const Icon(folderIcon),
  selected: chosen,
  onActivate: (folder) => setState(() => chosen = folder),
)
```

Every item that has some in it is a branch. A tap on it opens or closes it,
and also calls `onActivate`. A tap on its arrow only opens or closes it.

For the tab key, all of it is one thing. The arrow keys go through the items
that somebody can see, and open and close them.

All of it is as high as its items. If they need more space than there is,
put it into something that scrolls.

**`StyledTree(…)`**

- `required List<T> roots`: The items that aren't in a branch.
- `required List<T> Function(T item) childrenOf`: What is in an item, or an empty list.
- `required String Function(T item) labelOf`: The name of an item.
- `Widget? Function(T item)? iconOf`: What is before the name, such as an `Icon`.
- `T? selected`: The item that is chosen, such as the project that is open beside the tree. If this becomes another one, the branches around that open, and it scrolls into view.
- `ValueChanged<T>? onActivate`: Called for a tap on an item, and for the enter key or the space bar. Without this, somebody can only open and close the branches.
- `Set<T>? expanded`: The branches that are open. Without this, the tree keeps track of that.
- `Set<T> initiallyExpanded = const {}`: The branches that are open at the start, if there is no `expanded`.
- `ValueChanged<Set<T>>? onExpansionChanged`: Called with all branches that are open, after somebody has opened or closed one.
- `double indent = 16`: How far what is in a branch is moved in from it.
- `Style? itemStyle`: What each item looks like, on top of `StyledThemeData.treeItem`. While it is chosen, it is in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader calls the tree.
