# How the components are built

Every component does the same thing in three layers:

1. **Behavior** comes from [ui_core](https://pub.dev/packages/ui_core): what a
   tap, a key, a mouse and a screen reader do. If there is a `Raw…` widget for
   it, use that. Don't build a second one.
2. **Looks** are nothing but `Style`s of
   [animated_styled_widget](https://pub.dev/packages/animated_styled_widget).
   So every look can move to every other one, and an app can change all of it.
3. **Sensible looks without any style** come from `BaseLook`: the colors, the
   corners, the motion and the space that fit the page around the component.

## Where things are

| Folder | What is in it |
| --- | --- |
| `lib/src/components/` | One file for each component |
| `lib/src/` | What several of them share |
| `test/support/groups/` | All components, for the tests that go through them |
| `test/pictures/` | What they look like without a style |
| `skills/` | What a coding agent gets to know about the package |

## A component, step by step

```dart
class StyledTag extends StatelessWidget {
  const StyledTag({super.key, required this.label, this.style});

  /// The text.
  final String label;

  /// What it looks like, on top of [StyledThemeData.tag].
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final base = BaseLook.of(context);
    final look = lookOf(
      context,
      base: base,
      // Without any style.
      plain: Style(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        color: base.tint(0.08),
        shape: base.corners(0.75),
        motion: base.motion,
      ),
      // The one in the theme, and then the own one.
      part: (theme) => theme.tag,
      own: style,
    );
    return Place(
      look: look,
      child: Part(look: lookInside(look), child: Text(label)),
    );
  }
}
```

- `lookOf` puts the layers on top of each other, for the `states` that the
  component is in. With `answersTo`, a hovered or pressed component still
  changes if somebody only gave it a color.
- `Part` is one box. It moves to each new look. `Part.opening` is one that opens
  along with an `Animation`, from its `Style.hidden`.
- `Place` is the space around a whole component: its margin, which nobody can
  tap, and its alignment. The box in it gets its `lookInside`.
- Something that can be tapped is a `RawButton` in a `RawTapTargetPadding`. Its
  `builder` knows the states.
- A box that can have a color, and other components in it, has a `ground`:
  `base.inside(look).page`. Then the components in it fit that color.
- Anything else that moves is a `MovingBox`, not a `StyledContainer`. All these
  boxes tell what is in them which color the texts are going to have. So a
  component has its new look as soon as its page begins to get dark, and doesn't
  wait for the texts. Another font without another color is an `OtherFont`.
- Icons that a component draws by itself are `StyledGlyph`s.
- Icons beside a text are in an `IconsLikeText`, so they fit its size, and grow
  with the letters of the device. Where there is only space for an icon, that has
  `canGrow: false`.
- Texts that a component says by itself come from `RawWidgetsLocalizations`.
- What comes and goes between other things is in a `ComeAndGo`. Something that
  turns into something else, such as a number, is in a `Changing`.
- The key of something inside of a component is a `PartKey`. So a test of an app
  that looks for a key never finds one of ours.
- A `StyledContainer` is a lot of work, and there can be hundreds of rows. So a
  box that is only there for a text, or in case that something goes away one
  day, is a `LazyContainer`: it gets its container when it has to move for the
  first time. `Part`, `Place`, `ComeAndGo` and `Changing` do that by themselves.

## A new style in the theme

Write a documented field into `StyledThemeData`, and then let
`dart run tool/update_theme.dart` do the rest. The docs name the sizes that the
part has without a style.

A part that looks like another one uses the same style. The cross in a search
field and the one in a chip are both an `innerButton`, for example.

Some styles are for everything of a kind: `fields`, `boxes`, `popups` and
`titles`. If your part is one of these, give `lookOf` that `kind`, add the part to
`kinds` in `test/support/components.dart`, and name it in the docs of the kind.

If a part has the form of another one, but colors of its own, use `formOf`: all
buttons have the shape and the size of the `button`.

## The guide for coding agents

`skills/animated-styled-ui-screens/` tells an agent how to build an app with this
package. `SKILL.md` is written by hand, and so are `app.md`, `form.md` and `look.md` in
`references/`. All code in them is from `test/support/skill/`, where the tests run it. So
change it there, too. The two files in `assets/` are for the app of the reader.
`skill_test` compares them with those that run here.

Everything else in `references/` is made out of the comments in the code. Do this again
whenever you have changed a parameter or the docs of something that apps use:

```sh
dart run tool/update_skill.dart
```

`skill_test` says if somebody has forgotten that, and if the guide names something that
isn't there.

## Names

They are those of Flutter and of the design systems that are built with ui_core.

- `value` or `values` with `onChanged`. Without a callback, the component is
  disabled.
- `options` is a `Map` from each value to what somebody sees for it.
- `labelText`, `hintText`, `helperText`, `errorText`, `required`, `enabled` and
  `readOnly` for a field.
- `semanticLabel`, `focusNode` and `autofocus`.
- `onPressed` for whatever somebody taps.
- `style` is the component itself. Every other part has its own style, such as
  `thumbStyle`.
- Things in a list are small classes, and take their `label` or `title` by name.
- Sizes are pixels. What goes from 0 to 1 ends in `Fraction`.

## Tests

Put the component into its group in `test/support/groups/`, with everything that
it can have. Then all of this is tested:

- `design_test`: contrast, size of the targets, overflow, cursors, and what a
  screen reader gets. In light and dark, right to left, with large texts, and
  with other colors. These are the checks of `ui_core_test`.
- `told_test`: a screen reader knows what has changed. If your component moves
  something to another place without a `StyledContainer`, use the mixin
  `SortedForReader`.
- `keeps_page_test`: on Android, going back only closes what is open.
- `focus_in_view_test`, `focus_shows_test`: the tab key scrolls to it and away
  from it, and everybody sees where the focus is.
- `colors_test`: its texts are easy to read on every color that somebody gives
  it.
- `change_test`: a new theme, direction, text size or window leads to the same
  picture as a new component, and the way to it starts right away.
- `places_test`, `smooth_test`: nothing jumps, whatever changes.
- `space_test`: it works in a row, a list, a table, a tight box and on a small
  phone.
- `theme_test`: it uses all of its styles, and has the sizes that the docs name.
- `pictures_test`: it looks as before.
- `in_material_test`: it looks the same in an app with Material.

Some checks are only for a few components, so also add it to

- `keeps_state_test` if an app can put its own widgets into it,
- `design_details_test` if it is a field, a bar or something like that,
- `over_keyboard_test` if it opens in front of the page,
- `every_design_system_test` if `ui_core_test` has a test for exactly this kind of
  component, or if it writes a number. All packages on `ui_core` share those.

In the example, `smooth_test` plays with the pages and changes their look. No text and no
box may jump there, either.

What the component does has its own test file: every parameter, the keyboard, the
screen reader, and what happens when it changes while somebody uses it.

```sh
flutter test                                # everything
flutter test --dart-define=group=actions    # only one group
flutter test --update-goldens --dart-define=group=actions test/pictures_test.dart
```

Look at the new pictures before you commit them.

Tests also run in Chrome, except for those with `@TestOn('vm')`, which need
files:

```sh
flutter test --platform chrome test/tree_test.dart
```

Two things are different there. At the end of a page, the tab key leaves the app,
so use `pressTabAtTheEnd`. And the browser itself moves the cursor in a text
field, so use `pressKeyInField`.

## Comments and docs

Simple English in short sentences. The docs of a class start with what it is,
followed by a short example. A comment says why, not what.
