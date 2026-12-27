part of '../stint_styled.dart';

/// The second place: every task, and the one that is open beside them.
extension _Tasks on _WorkspaceState {
  // A task that is open on a phone is a page in front of the list. It belongs
  // to this place, so the navigation of the app stays as it is.
  Widget tasks() => _Places(
    navigator: taskNavigator,
    model: model,
    builder: (context, width) {
      final isWide = width >= _wide;
      // A table needs the whole width. A task opens in front of it.
      final isTable = isWide && model.taskLayout == TaskLayout.table;
      final isBeside = isWide && !isTable;
      return RawListDetail<String>(
        sideBySide: isBeside,
        selectedItem: model.draft?.task.id,
        onSelectedItemChanged: (id) {
          if (id == null) model.openTask(null);
        },
        listWidth: 440,
        listBuilder: (_) => StintPane.list(
          child: StyledToaster(
            key: tasksSide,
            child: _TaskList(workspace: this, isWide: isWide, isTable: isTable),
          ),
        ),
        detailRouteBuilder: (builder) => StyledPageRoute(builder: builder),
        detailBuilder: (_, id) => StintPane.detail(
          child: StyledToaster(
            // There can be two at once while one page takes the place of
            // another.
            key: isBeside ? detailSide : null,
            child: _TaskEditor(key: ValueKey(id), workspace: this, id: id),
          ),
        ),
        emptyDetailBuilder: (_) => _NothingOpen(
          maxWidth: _TaskEditor.maxWidth,
          title: words.taskDetail,
          isShown: model.hasRowToOpen,
          icon: LucideIcons.mousePointer2,
          text: words.chooseTask,
          hint: words.chooseTaskHelp,
        ),
      );
    },
  );

  /// Opens a new task, if somebody may leave the one that is open.
  Future<void> create() async {
    if (await mayLeave() && mounted) model.newTask();
  }

  /// What can be done with one or more tasks.
  List<StyledMenuItem> actionsFor(Set<String> ids) {
    final areDone =
        ids.isNotEmpty &&
        model.data.tasks
            .where((task) => ids.contains(task.id))
            .every((task) => task.done);
    return [
      StyledMenuItem(
        label: areDone ? words.reopen : words.complete,
        icon: const Icon(LucideIcons.circleCheck),
        onPressed: () =>
            _change(ids, () => model.changeTasks(ids, done: !areDone)),
      ),
      StyledMenuItem(
        label: words.move,
        icon: const Icon(LucideIcons.folderInput),
        onPressed: () => _move(ids),
      ),
      StyledMenuItem(
        label: words.delete,
        icon: const Icon(LucideIcons.trash2),
        isDestructiveAction: true,
        onPressed: () => _change(ids, () {
          final deleted = model.deleteTasks(ids);
          showStyledToast(
            context: tasksSide.currentContext ?? context,
            message: words.deleted,
            icon: const Icon(LucideIcons.trash2),
            actionLabel: words.undo,
            onAction: () => model.undoDelete(deleted),
          );
        }),
      ),
    ];
  }

  Future<void> _change(Set<String> ids, VoidCallback change) async {
    if (ids.contains(model.draft?.task.id) && !await mayLeave()) return;
    if (mounted) change();
  }

  Future<void> _move(Set<String> ids) async {
    final project = await _openSheet<String>(
      context,
      title: words.move,
      builder: (context) => StyledListSection(
        children: [
          for (final project in projects)
            StyledListTile(
              leading: const Icon(LucideIcons.folder),
              title: Text(words.text(project.name)),
              onPressed: () => Navigator.pop(context, project.id),
            ),
        ],
      ),
    );
    if (project == null || !mounted) return;
    await _change(ids, () => model.changeTasks(ids, project: project));
  }
}

/// How wide a place has to be for a list and what is open beside each other.
const _wide = 840.0;

/// A place with a list, and with pages of its own in front of it on a phone.
class _Places extends StatelessWidget {
  const _Places({
    required this.navigator,
    required this.model,
    required this.builder,
  });

  final GlobalKey<NavigatorState> navigator;
  final StintController model;
  final Widget Function(BuildContext context, double width) builder;

  @override
  Widget build(BuildContext context) => NavigatorPopHandler<void>(
    onPopWithResult: (_) => navigator.currentState?.maybePop(),
    child: Semantics(
      explicitChildNodes: true,
      child: Navigator(
        key: navigator,
        onGenerateRoute: (_) => PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => ListenableBuilder(
            listenable: model,
            builder: (_, _) => LayoutBuilder(
              builder: (context, box) => builder(context, box.maxWidth),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The place beside a list, until somebody opens something in it.
class _NothingOpen extends StatelessWidget {
  const _NothingOpen({
    required this.maxWidth,
    required this.title,
    required this.isShown,
    required this.icon,
    required this.text,
    required this.hint,
  });

  /// How wide the content of what opens here can become.
  final double maxWidth;

  final String title;

  /// Whether there is anything that could be opened.
  final bool isShown;

  final IconData icon;
  final String text, hint;

  @override
  Widget build(BuildContext context) => _InWideWindow(
    maxWidth: maxWidth,
    builder: (context, beside) => StyledScaffold(
      appBar: StyledAppBar(style: _InWideWindow.barStyle(beside), title: title),
      body: isShown
          ? Center(
              child: SingleChildScrollView(
                child: StyledEmptyState(
                  icon: Icon(icon),
                  title: text,
                  message: hint,
                ),
              ),
            )
          : const SizedBox.expand(),
    ),
  );
}

class _TaskList extends StatelessWidget {
  const _TaskList({
    required this.workspace,
    required this.isWide,
    required this.isTable,
  });

  final _WorkspaceState workspace;

  /// Whether there is space for a table.
  final bool isWide;

  /// Whether the tasks are in a table now.
  final bool isTable;

  StintController get model => workspace.model;
  StintWords get words => workspace.words;

  /// A table opens tasks in front of it, so one beside a list closes first.
  Future<void> _show(TaskLayout layout) async {
    if (layout == TaskLayout.table && model.draft != null) {
      if (!await workspace.mayLeave()) return;
      model.openTask(null);
    }
    model.showLayout(layout);
  }

  void _reset() {
    workspace.search.clear();
    model.filter((filters) => filters.reset());
  }

  @override
  Widget build(BuildContext context) {
    final tasks = model.visible;
    final isReady = model.state == DataState.ready;
    return _Page(
      title: words.tasks,
      subtitle: isReady ? words.totalTasks(tasks.length) : null,
      actions: [
        StyledIconButton(
          icon: const Icon(LucideIcons.listPlus),
          semanticLabel: words.newTask,
          onPressed: workspace.create,
        ),
        StyledIconButton(
          icon: const Icon(LucideIcons.refreshCw),
          semanticLabel: words.refresh,
          onPressed: model.refresh,
        ),
        workspace.commandButton,
      ],
      onRefresh: model.refresh,
      child: _Stack(
        spacing: 12,
        children: [
          StyledSearchField(
            controller: workspace.search,
            hintText: words.search,
            onChanged: (text) => model.filter((it) => it.search = text),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FilterButton(model: model, isWide: isWide, onReset: _reset),
              StyledButton.plain(
                icon: const Icon(LucideIcons.listChecks),
                onPressed: model.toggleSelection,
                child: Text(
                  model.selecting ? words.stopSelecting : words.select,
                ),
              ),
              if (isWide)
                StyledSegmentedButton(
                  semanticLabel: words.view,
                  value: model.taskLayout,
                  options: {
                    for (final layout in TaskLayout.values)
                      layout: Text(words.layoutName(layout)),
                  },
                  onChanged: _show,
                ),
            ],
          ),
          if (model.filters.count > 0) _chips(),
          if (model.selecting) _selection(),
          workspace.loaded(
            () => tasks.isEmpty
                ? _empty()
                : isTable
                ? _table(tasks)
                : StyledListSection(
                    children: [for (final task in tasks) _row(context, task)],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _empty() {
    final isFiltered = model.data.tasks.isNotEmpty && model.filters.active;
    return StyledEmptyState(
      icon: Icon(isFiltered ? LucideIcons.searchX : LucideIcons.clipboardList),
      title: isFiltered ? words.noMatches : words.noTasks,
      message: isFiltered ? words.searchHelp : words.allClear,
      actions: [
        if (isFiltered)
          StyledButton.secondary(onPressed: _reset, child: Text(words.reset)),
      ],
    );
  }

  /// Every filter that is on, and a way to take it off again.
  Widget _chips() => StyledChipGroup(
    children: [
      for (final (:label, :clear) in model.activeFilters)
        StyledChip(label: label, onDeleted: clear),
    ],
  );

  Widget _selection() {
    final ids = model.selected;
    final actions = workspace.actionsFor(ids);
    return _Stack(
      spacing: 6,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(words.selected(ids.length)),
            ),
            StyledButton.plain(
              onPressed: model.selectResults,
              child: Text(words.selectAll),
            ),
          ],
        ),
        // What doesn't fit is in a menu.
        StyledToolbar(
          semanticLabel: words.actions,
          overflowBuilder: (context, hidden) => StyledMenuButton.icon(
            semanticLabel: words.more,
            items: [for (final index in hidden) actions[index]],
          ),
          children: [
            for (final action in actions)
              StyledButton.plain(
                icon: action.icon,
                onPressed: ids.isEmpty ? null : action.onPressed,
                child: Text(action.label),
              ),
          ],
        ),
      ],
    );
  }

  Widget _row(BuildContext context, Task task) {
    final isSelecting = model.selecting;
    final isSelected = model.selected.contains(task.id);
    final actions = workspace.actionsFor({task.id});
    // All of this stays the same while somebody selects some of the rows, so
    // the checkbox moves in, and the menus go away.
    return StyledContextMenu(
      key: ValueKey(task.id),
      semanticLabel: words.actions,
      items: isSelecting ? const [] : actions,
      child: StyledListTile(
        // Then the whole row is the checkbox.
        leading: isSelecting
            ? StyledCheckbox(
                value: isSelected,
                onChanged: (_) => model.toggleSelection(task.id),
              )
            : Icon(
                task.done ? LucideIcons.circleCheck : LucideIcons.circleDashed,
                size: 18,
                color: _faintIn(context),
              ),
        title: Text(words.text(task.title)),
        subtitle: Text(
          '${model.projectName(task.project)}${words.dot}'
          '${words.shortDate(task.due)}',
        ),
        trailing: isSelecting
            ? null
            : StyledMenuButton.icon(
                semanticLabel: '${words.actions}${words.dot}${task.id}',
                items: actions,
              ),
        selected: isSelecting ? isSelected : model.draft?.task.id == task.id,
        onPressed: isSelecting ? null : () => workspace.open(task),
      ),
    );
  }

  Widget _table(List<Task> tasks) {
    final filters = model.filters;
    return StyledDataTable<Task>(
      // With other filters, it starts again with its first page.
      key: ValueKey((model.selecting, filters.count, filters.status)),
      rows: tasks,
      rowId: (task) => task.id,
      pageSize: TaskRows.pageSizeOf(model),
      selected: model.selecting ? model.selected : null,
      onSelectedChanged: (ids) {
        model.pick(model.selected.difference(ids.cast()), on: false);
        model.pick(ids.cast());
      },
      onRowPressed: workspace.open,
      columns: [
        for (final id in taskColumnIds)
          StyledDataColumn(
            label: taskHeading(words, id),
            textOf: (task) => model.table.textOf(task, id),
            sortKey: taskSortKey(model, id),
            isNumeric: id == 'estimate',
            flex: id == 'title' ? 3 : 2,
          ),
      ],
    );
  }
}

/// Opens the filters: beside the list that they change, or in a sheet that
/// changes it at the end.
class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.model,
    required this.isWide,
    required this.onReset,
  });

  final StintController model;
  final bool isWide;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final words = model.words;
    final count = model.filters.count;
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        const Icon(LucideIcons.listFilter, size: 16),
        Flexible(
          child: Text(count == 0 ? words.filters : words.filtersKey(count)),
        ),
      ],
    );
    if (!isWide) {
      return StyledButton.secondary(
        onPressed: () => _openSheet<void>(
          context,
          title: words.filters,
          builder: (_) => _FilterSheet(model: model, onReset: onReset),
        ),
        child: label,
      );
    }
    return StyledPopover.secondary(
      semanticLabel: words.filters,
      popoverStyle: const Style(width: 380),
      builder: (context, close) => ListenableBuilder(
        listenable: model,
        builder: (context, _) => SingleChildScrollView(
          child: _Stack(
            children: [
              _FilterFields(
                model: model,
                filters: model.filters,
                onChanged: model.filter,
                isLive: true,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StyledButton.plain(
                  onPressed: onReset,
                  child: Text(words.reset),
                ),
              ),
            ],
          ),
        ),
      ),
      child: label,
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.model, required this.onReset});

  final StintController model;
  final VoidCallback onReset;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _filters = widget.model.filters.copy();

  @override
  Widget build(BuildContext context) {
    final words = widget.model.words;
    return _Stack(
      children: [
        _FilterFields(
          model: widget.model,
          filters: _filters,
          onChanged: (change) => setState(() => change(_filters)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StyledButton(
              onPressed: () {
                widget.model.filter((filters) => filters.take(_filters));
                Navigator.pop(context);
              },
              child: Text(words.apply),
            ),
            StyledButton.plain(
              onPressed: () {
                widget.onReset();
                Navigator.pop(context);
              },
              child: Text(words.reset),
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterFields extends StatelessWidget {
  const _FilterFields({
    required this.model,
    required this.filters,
    required this.onChanged,
    this.isLive = false,
  });

  final StintController model;
  final TaskFilters filters;
  final void Function(void Function(TaskFilters filters) change) onChanged;

  /// Whether the list changes at once. Then everything is visible, because a
  /// menu in front of a popover would be one layer too many.
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final words = model.words;
    final people = {
      for (final person in team) person.id: words.text(person.name),
    };
    final labels = {
      for (final label in Label.values) label: words.labelName(label),
    };
    final status = {
      for (final status in TaskStatus.values) status: words.statusName(status),
    };
    final sort = {
      for (final sort in TaskSort.values) sort: words.sortName(sort),
    };
    final projectNames = {
      for (final project in projects) project.id: words.text(project.name),
    };
    void setStatus(TaskStatus value) => onChanged((it) => it.status = value);
    void setSort(TaskSort value) => onChanged((it) => it.sort = value);
    void setPeople(Set<String> value) =>
        onChanged((it) => it.assignees = value);
    void setLabels(Set<Label> value) => onChanged((it) => it.labels = value);
    return _Stack(
      spacing: 16,
      children: [
        if (isLive)
          _Halves(
            isWide: true,
            first: StyledRadioGroup(
              labelText: words.status,
              value: filters.status,
              options: status,
              onChanged: setStatus,
            ),
            second: StyledRadioGroup(
              labelText: words.sort,
              value: filters.sort,
              options: sort,
              onChanged: setSort,
            ),
          )
        else
          StyledSelect(
            labelText: words.status,
            value: filters.status,
            options: status,
            onChanged: setStatus,
          ),
        StyledCheckboxGroup(
          labelText: words.project,
          values: filters.projects,
          options: projectNames,
          onChanged: (value) => onChanged((it) => it.projects = value),
        ),
        if (isLive) ...[
          StyledCheckboxGroup(
            labelText: words.assignee,
            values: filters.assignees,
            options: people,
            onChanged: setPeople,
          ),
          StyledCheckboxGroup(
            labelText: words.labels,
            values: filters.labels,
            options: labels,
            onChanged: setLabels,
          ),
        ] else ...[
          StyledMultiSelect(
            labelText: words.assignee,
            hintText: words.anyone,
            values: filters.assignees,
            options: people,
            onChanged: setPeople,
          ),
          StyledMultiSelect(
            labelText: words.labels,
            hintText: words.anyLabel,
            values: filters.labels,
            options: labels,
            onChanged: setLabels,
          ),
          StyledSelect(
            labelText: words.sort,
            value: filters.sort,
            options: sort,
            onChanged: setSort,
          ),
        ],
      ],
    );
  }
}
