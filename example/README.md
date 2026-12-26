# animated_styled_ui example

Shows all components of
[animated_styled_ui](https://pub.dev/packages/animated_styled_ui) in six looks, and
lets you make one of your own. Run it with:

```sh
flutter run
```

| Page | Shows | Code |
| --- | --- | --- |
| Components | Every component | [components_page.dart](lib/components_page.dart) |
| Sign up | A form that checks what somebody types | [sign_up_page.dart](lib/sign_up_page.dart) |
| Player | Buttons and sliders that only have icons, and a sheet | [player_page.dart](lib/player_page.dart) |
| Theme | A color, corners and a motion for the whole app | [theme_page.dart](lib/theme_page.dart) |

The six looks are in [looks.dart](lib/looks.dart). Each of them is only a
`StyledThemeData`, and "Sketch" also has painters that draw its lines.

There is only a `WidgetsApp` around the pages, so nothing here comes from Material but
its icons.
