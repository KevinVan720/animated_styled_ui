# animated_styled_ui example

Shows all components of
[animated_styled_ui](https://pub.dev/packages/animated_styled_ui) in six looks, and
lets you make one of your own. Run it with:

```sh
flutter run
```

| Page | Shows | Code |
| --- | --- | --- |
| Components | Every component, in groups | [gallery](lib/gallery) |
| Sign up | A form that checks what somebody types | [sign_up_page.dart](lib/sign_up_page.dart) |
| Player | Buttons and sliders that only have icons, and a sheet | [player_page.dart](lib/player_page.dart) |
| Theme | A color, corners and a motion for the whole app | [theme_page.dart](lib/theme_page.dart) |

The six looks are in [looks](lib/looks), as code to copy. Each of them is only a
`StyledThemeData`, and "Sketch" also has painters that draw its lines.

Nothing here comes from Material but its icons. For a whole app with the same looks, see
[Stint](https://github.com/KevinVan720/animated_styled_ui/tree/main/stint), a planner
for a team.
