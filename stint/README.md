# Stint

A planner for a small team and its agents, built with `animated_styled_ui`: the
timer that runs now, a plan for the day, a board with the tasks, projects with
their files, chats, and the hours of the week. When an agent isn't sure, its
question is on the first page, and can be answered right there.

It is the same app that [the design systems on ui_core][stint] are shown with.
What the app does comes from there: the team, its agents, their tasks, all words,
and how a page is set out in windows of every size. The components and the looks
are from here.

What is special about this one: **it turns into another look while it runs.** The
paintbrush at the side changes it, and so do Settings and the search (⌘ or Ctrl,
and K). Every shape, color and size moves there.

```sh
flutter run
```

The address of the web version can say where it opens, and how:

- `page=today`, `tasks`, `detail`, `time`, `report`, `projects`, `project`,
  `team`, `chats`, `chat` or `settings`.
- `id=guide` for one of the projects, and `id=tally` for a chat.
- `layout=list` for the tasks as a list instead of on a board.
- `preset=round`, `plain`, `bloom`, `soft`, `print`, `cut` or `sketch`.
- `brightness=dark` or `light`, `density=compact`, and `scale=1.5` for larger texts.
- `lang=ar`, `es` or `zh`.

So `?page=project&id=guide&preset=sketch&brightness=dark` is the field guide, drawn
by hand, at night.

[stint]: https://github.com/wenkaifan0720/flutter_design_systems/tree/main/site/study
