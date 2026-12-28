# animated_styled_ui example

Shows all components of
[animated_styled_ui](https://pub.dev/packages/animated_styled_ui) in seven looks, and
lets you make one of your own. Run it with:

```sh
flutter run
```

| Page | Shows | Code |
| --- | --- | --- |
| Shapes | Boxes that turn into other shapes: the weather of a day, a button that becomes its menu, a ticket to tear off | [scenes](lib/scenes) |
| Chat | Somebody who cuts out shapes. Ask, speak or pick one, and see what changes in its code | [chat](lib/chat) |
| Components | Every component, in groups, and a form that checks what somebody types | [gallery](lib/gallery) |
| Player | Covers that dance to their song, a slider with waves, and a sheet | [player_page.dart](lib/player_page.dart) |
| Theme | A color, corners and a motion for the whole app | [theme_page.dart](lib/theme_page.dart) |

The seven looks are in [looks](lib/looks), as code to copy. Each of them is only a
`StyledThemeData`, and "Sketch" also has painters that draw its lines.

Most shapes come from [morphable_shape](https://pub.dev/packages/morphable_shape). A few
more are in [shapes.dart](lib/shapes.dart): petals, waves, a heart, a cloud, a moon. Any
of them can turn into any other one.

Nothing here comes from Material but its icons. For a whole app with the same looks, see
[Stint](https://github.com/KevinVan720/animated_styled_ui/tree/main/stint), a planner
for a team.
