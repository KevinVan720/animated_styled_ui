part of '../stint_styled.dart';

/// A task that is open: its details, or what the team says about it.
class _TaskEditor extends StatefulWidget {
  const _TaskEditor({super.key, required this.workspace, required this.id});

  /// How wide the form can become.
  static const double maxWidth = 620;

  final _WorkspaceState workspace;
  final String id;

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  _WorkspaceState get workspace => widget.workspace;
  StintController get model => workspace.model;
  StintWords get words => model.words;

  late final TextEditingController _title, _notes;

  @override
  void initState() {
    super.initState();
    String text(TeamText? text) => text == null ? '' : words.text(text);
    final task = model.draft?.task;
    _title = TextEditingController(text: text(task?.title));
    _notes = TextEditingController(text: text(task?.notes));
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (await workspace.mayLeave() && mounted) model.openTask(null);
  }

  /// From the task to its project, or to all of them.
  Future<void> _goUp([String? project]) async {
    if (!await workspace.mayLeave() || !mounted) return;
    project == null
        ? model.navigate(Place.projects)
        : model.showProject(project);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => switch (model.draft) {
      final draft? when draft.task.id == widget.id => ListenableBuilder(
        listenable: draft,
        builder: (context, _) => PopScope<Object?>(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _close();
          },
          child: _page(context, draft),
        ),
      ),
      _ => const SizedBox.shrink(),
    },
  );

  Widget _page(BuildContext context, TaskDraft draft) {
    final isPhone = MediaQuery.widthOf(context) < 600;
    final isCommenting = !draft.isNew && model.taskView == TaskView.comments;
    final unread = model.unread(widget.id);
    return _Page(
      title: draft.isNew ? words.newTask : words.taskDetail,
      subtitle: draft.task.id,
      onBack: _close,
      maxWidth: _TaskEditor.maxWidth,
      footer: isCommenting
          ? _composer()
          : Align(
              alignment: AlignmentDirectional.centerEnd,
              heightFactor: 1,
              child: StyledButton(
                style: isPhone ? const Style(width: double.infinity) : null,
                onPressed: draft.dirty ? workspace.saveWithKeyboard : null,
                child: Text(words.save),
              ),
            ),
      child: _Stack(
        spacing: 16,
        children: [
          if (!draft.isNew) ...[
            if (!isPhone)
              StyledBreadcrumb(
                crumbs: [
                  StyledCrumb(label: words.projects, onPressed: _goUp),
                  StyledCrumb(
                    label: model.projectName(draft.original.project),
                    onPressed: () => _goUp(draft.original.project),
                  ),
                  StyledCrumb(label: words.text(draft.original.title)),
                ],
              ),
            StyledTabBar(
              selectedIndex: model.taskView.index,
              onChanged: (index) => model.showTask(TaskView.values[index]),
              tabs: [
                StyledTab(label: words.details),
                StyledTab(
                  label: words.comments,
                  semanticLabel: unread == 0
                      ? null
                      : '${words.comments}${words.unreadSuffix(unread)}',
                  badge: StyledBadge(count: unread),
                ),
              ],
            ),
          ],
          if (isCommenting)
            _comments()
          else ...[
            _fields(draft),
            if (!draft.isNew) ...[
              _Files(workspace: workspace, task: draft.original),
              _facts(draft.original),
            ],
          ],
        ],
      ),
    );
  }

  Widget _fields(TaskDraft draft) {
    final task = draft.task;
    final errors = draft.submitted ? draft.errors(words) : const {};
    return _Stack(
      spacing: 16,
      children: [
        StyledTextField(
          labelText: words.title,
          controller: _title,
          errorText: errors['title'],
          onChanged: (text) => draft.title(text, words.language),
        ),
        StyledTextField(
          labelText: words.notes,
          controller: _notes,
          minLines: 3,
          maxLines: 8,
          onChanged: (text) => draft.notes(text, words.language),
        ),
        StyledSelect(
          labelText: words.project,
          value: task.project,
          options: {
            for (final project in projects)
              project.id: words.text(project.name),
          },
          onChanged: (id) => draft.edit(task.copyWith(project: id)),
        ),
        StyledCombobox<String>(
          labelText: words.assignee,
          hintText: words.selectPerson,
          value: task.assignee,
          options: {
            for (final person in team) person.id: words.text(person.name),
          },
          onChanged: (id) => draft.edit(task.copyWith(assignee: id)),
        ),
        StyledDatePicker(
          labelText: words.due,
          value: draft.dueIncomplete ? null : task.due,
          firstDate: DateTime(2020),
          lastDate: DateTime(2040, 12, 31),
          currentDate: studyToday,
          errorText: errors['due'],
          onChanged: draft.setDue,
        ),
        StyledNumberField(
          labelText: words.estimate,
          value: task.estimate.toDouble(),
          min: 5,
          max: 480,
          step: 5,
          onChanged: (minutes) => draft.edit(
            task.copyWith(estimate: minutes?.round() ?? task.estimate),
          ),
        ),
        StyledField(
          labelText: words.priority,
          child: StyledSegmentedButton(
            semanticLabel: words.priority,
            value: task.priority,
            options: {
              for (final priority in Priority.values)
                priority: Text(words.priorityName(priority)),
            },
            onChanged: (priority) =>
                draft.edit(task.copyWith(priority: priority)),
          ),
        ),
        StyledField(
          labelText: words.labels,
          child: StyledChipGroup(
            children: [
              for (final label in Label.values)
                StyledChip(
                  label: words.labelName(label),
                  selected: task.labels.contains(label),
                  onSelected: (_) => draft.toggle(label),
                ),
            ],
          ),
        ),
        StyledCheckbox(
          value: task.done,
          onChanged: (isDone) => draft.edit(task.copyWith(done: isDone)),
          label: Text(words.done),
        ),
        StyledSwitch(
          value: task.reminder,
          onChanged: (isOn) => draft.edit(task.copyWith(reminder: isOn)),
          label: Text(words.reminder),
        ),
        if (task.reminder)
          StyledTimePicker(
            labelText: words.reminderTime,
            value: RawTimeOfDay(
              hour: task.reminderMinute ~/ 60,
              minute: task.reminderMinute % 60,
            ),
            onChanged: (time) {
              if (time == null) return;
              draft.edit(
                task.copyWith(reminderMinute: time.hour * 60 + time.minute),
              );
            },
          ),
      ],
    );
  }

  /// What somebody can look up here, but not change.
  Widget _facts(Task task) {
    final now = model.repository.now();
    final minutes = model.trackedOn(task.id, now);
    return StyledDescriptionList(
      items: [
        for (final (term, description) in [
          (words.createdBy, model.personName(task.createdBy)),
          (words.created, words.stamp(task.created, now)),
          (words.lastEdited, words.stamp(task.edited, now)),
          (
            words.timeTracked,
            minutes == 0 ? words.noTimeYet : words.duration(minutes),
          ),
        ])
          StyledDescription(term: term, description: Text(description)),
      ],
    );
  }

  Widget _comments() => model.thread(widget.id).isEmpty
      ? StyledEmptyState(
          icon: const Icon(LucideIcons.messageSquare),
          title: words.noComments,
        )
      : TaskThread(
          model: model,
          task: widget.id,
          day: (context, name) => Center(child: _Note(name)),
          bubble: (context, item) => StyledMessageBubble(
            text: words.text(item.comment.text),
            outgoing: item.comment.person == 'maya',
            position: item.position,
            sender: model.personName(item.comment.person),
            time: item.comment.at,
            status: item.comment.status,
          ),
        );

  /// Return sends, and with Shift it starts a new line.
  Widget _composer() => CommentField(
    onSend: (text) => model.comment(widget.id, text),
    builder: (context, controller, onSend) => StyledTextField(
      controller: controller,
      hintText: words.writeComment,
      minLines: 1,
      maxLines: 5,
      trailing: StyledIconButton(
        icon: const Icon(LucideIcons.sendHorizontalDir),
        semanticLabel: words.send,
        onPressed: onSend,
      ),
    ),
  );
}

/// The files of a task, and a place for more of them.
class _Files extends StatelessWidget {
  const _Files({required this.workspace, required this.task});

  final _WorkspaceState workspace;
  final Task task;

  StintController get model => workspace.model;
  StintWords get words => model.words;

  void _remove(BuildContext context, Attachment file) {
    final removed = model.removeAttachment(file.id);
    if (removed == null || file.uploading) return;
    showStyledToast(
      context: context,
      message: words.fileRemoved(words.text(file.name)),
      icon: const Icon(LucideIcons.trash2),
      actionLabel: words.undo,
      onAction: () => model.restoreAttachment(removed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final files = model.attachments(task.id);
    final loaded = [
      for (final file in files)
        if (!file.uploading) file,
    ];
    final uploads = {
      for (final file in files)
        StyledUploadFile(
          name: words.text(file.name),
          detailText: file.uploading
              ? words.uploading(file.sent)
              : words.metaLine([
                  words.fileSize(file.size),
                  model.personName(file.person),
                ]),
          progress: file.uploading ? file.sent : null,
          leading: _Thumbnail(file: file),
          onPressed: file.uploading
              ? null
              : () => _openSheet<void>(
                  context,
                  title: words.attachments,
                  width: 760,
                  builder: (context) => _Viewer(
                    model: model,
                    files: loaded,
                    initialIndex: loaded.indexOf(file),
                    onRemoved: (file) => _remove(context, file),
                  ),
                ),
        ): file,
    };
    final isPhone = MediaQuery.widthOf(context) < 600;
    return StyledField(
      labelText: words.attachments,
      child: FileDropTarget(
        onDrop: (files) => model.attach(task.id, files),
        builder: (context, isDragging) => StyledFileUpload(
          buttonLabel: words.addFiles,
          hintText: takesDroppedFiles && !isPhone
              ? words.dropFiles
              : words.attachHelp,
          isDragging: isDragging,
          onPressed: () => model.addFiles(task.id),
          onRemoved: (upload) => _remove(context, uploads[upload]!),
          files: uploads.keys.toList(),
        ),
      ),
    );
  }
}

IconData _iconOf(Attachment file) => file.kind == AttachmentKind.document
    ? LucideIcons.fileText
    : LucideIcons.image;

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.file});

  final Attachment file;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 34,
    child: switch (file.picture) {
      final picture? => StyledMedia(
        image: picture,
        style: const Style(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(6)),
          ),
        ),
      ),
      null => Icon(_iconOf(file), size: 22, color: _faintIn(context)),
    },
  );
}

/// The files, one after the other. Arrow keys go to the next one, too.
class _Viewer extends StatefulWidget {
  const _Viewer({
    required this.model,
    required this.files,
    required this.initialIndex,
    required this.onRemoved,
  });

  final StintController model;
  final List<Attachment> files;
  final int initialIndex;
  final ValueChanged<Attachment> onRemoved;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final _pages = RawCarouselController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final files = widget.files;
    final words = widget.model.words;
    return ViewerKeys(
      pager: _pages,
      count: files.length,
      child: _Stack(
        spacing: 12,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: StyledCarousel(
              controller: _pages,
              itemCount: files.length,
              semanticLabel: words.attachments,
              itemBuilder: (context, index) => _picture(files[index]),
            ),
          ),
          ListenableBuilder(
            listenable: _pages,
            builder: (context, _) {
              final file = files[_pages.page.clamp(0, files.length - 1)];
              return _Stack(
                spacing: 4,
                children: [
                  Text(
                    words.text(file.name),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  _Note(
                    '${words.fileSize(file.size)}${words.dot}'
                    '${words.addedBy(widget.model.personName(file.person), file.at, widget.model.repository.now())}',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StyledButton.destructive(
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onRemoved(file);
                        },
                        child: Text(words.removeFile),
                      ),
                      StyledButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(words.close),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _picture(Attachment file) {
    final words = widget.model.words;
    return Semantics(
      label: words.text(file.name),
      image: file.picture != null,
      child: StyledCard(
        style: const Style(padding: EdgeInsets.zero),
        child: AttachmentPicture(
          file,
          fit: BoxFit.contain,
          fallback: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(_iconOf(file), size: 40),
                Text('${fileType(file)}${words.dot}${words.noPreview}'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
