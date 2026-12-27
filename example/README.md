# animated_styled_ui example

Shows all components of
[animated_styled_ui](https://pub.dev/packages/animated_styled_ui) in seven looks, and
lets you make one of your own. Run it with:

```sh
flutter run
```

| Page | Shows | Code |
| --- | --- | --- |
| Shapes | Boxes that turn into other shapes: the weather of a day, a menu that grows out of its button, somebody who types | [scenes](lib/scenes) |
| Components | Every component, in groups | [gallery](lib/gallery) |
| Sign up | A form that checks what somebody types, and a button that shows how far it is | [sign_up_page.dart](lib/sign_up_page.dart) |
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
