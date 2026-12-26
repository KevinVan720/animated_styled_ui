# animated_styled_ui

Buttons, switches, menus, dialogs and more that only need a style. They move smoothly
from any style to the next, and they work with a finger, a mouse, a keyboard and a
screen reader, in any Flutter app.

<img src="https://raw.githubusercontent.com/KevinVan720/animated_styled_ui/main/screenshots/demo.webp" width="760" alt="A mouse clicks through a page with buttons, sliders, checkboxes and fields. Each time that it chooses another look, everything on the page turns into that: from plain black and white to indigo, violet gradients, thick black lines, green paper, and lines drawn by hand.">

```sh
flutter pub add animated_styled_ui
```

## Usage

```dart
import 'package:animated_styled_ui/animated_styled_ui.dart';

StyledSwitch(
  value: isDark,
  onChanged: (isDark) => setState(() => this.isDark = isDark),
  label: const Text('Dark mode'),
)
```

This works without any style, on a light and on a dark page. To make it your own,
add one. The `style` is always for the component itself, and every other part has
its own:

```dart
StyledSwitch(
  value: isDark,
  onChanged: (isDark) => setState(() => this.isDark = isDark),
  style: const Style(
    color: Color(0xFFFDE68A),
    selected: Style(color: Color(0xFF1E1B4B)),
  ),
  thumbStyle: const Style(
    color: Color(0xFFF59E0B),
    selected: Style(color: Color(0xFFE0E7FF)),
  ),
)
```

A `Style` has colors, gradients, shapes, borders, shadows, sizes, texts and
more, and other styles for its states: `hovered`, `focused`, `pressed`,
`selected`, `error`, `disabled` and so on. It comes from
[animated_styled_widget](https://pub.dev/packages/animated_styled_widget), which has
[a list of everything in it](https://github.com/KevinVan720/animated_styled_widget#all-properties).

## One look for the whole app

One color is a start. In the `builder` of your app, a theme is above all of its pages:

```dart
MaterialApp(
  builder: (context, child) => StyledTheme(
    data: const StyledThemeData(
      accentColor: Color(0xFF4F46E5),
      cornerRadius: 12,
    ),
    child: child!,
  ),
  home: page,
)
```

`accentColor` is for everything that is filled or switched on, `surfaceColor` for
what is in front of the page, and `errorColor` for what is wrong. `cornerRadius` is for
buttons, fields, menus and dialogs, and `motion` for how everything moves.

A theme can also have a style for every part of every component:

```dart
const theme = StyledThemeData(
  accentColor: Color(0xFFFFE04A),
  cornerRadius: 0,
  button: Style(
    side: BorderSide(color: Color(0xFF111111), width: 2.5),
    shadows: [BoxShadow(color: Color(0xFF111111), offset: Offset(4, 4))],
    pressed: Style(offset: Offset(4, 4), shadows: []),
  ),
  switchTrack: Style(shape: RoundedRectangleBorder()),
  switchThumb: Style(color: Color(0xFF111111), shape: RoundedRectangleBorder()),
);
```

Here is one page with six themes. Nothing else about it is different:

<img src="https://raw.githubusercontent.com/KevinVan720/animated_styled_ui/main/screenshots/looks.webp" width="760" alt="A music player in six looks: plain black and white, indigo, soft with violet gradients, printed with thick black lines, cut out of green paper, and drawn by hand.">

- **A theme in another one goes on top of it**, so it only needs what is different.
  What a light and a dark theme have in common can be in one around both.
- **A dark page needs nothing.** If the text around a component is light, the page must
  be dark. For other colors, give the `StyledTheme` other data, and everything fades
  from one look to the other one.
- **What opens looks like its page.** Menus, dialogs and messages have the theme of the
  page that they belong to.
- **Your own widgets can match.** `StyledTheme.of(context)` has all colors and styles.
- **A theme can be saved**, with `toJson` and `StyledThemeData.fromJson`.

### What you don't have to think about

What you leave out fits what you set:

- **Texts and marks can be read on any color.** On a yellow button, the text is black,
  and on a blue one, white. If you give a text a color, it keeps it.
- **States show on any color.** Under a mouse, everything gets a little darker or
  lighter. What is selected, wrong, disabled or has the focus still looks like that,
  until you give it a style for it.
- **What belongs to a color goes with it.** If your theme makes blue buttons turn
  green under a mouse, a button that you make red doesn't.

## Components

| Component | | Its parts, and their names in a theme |
| --- | --- | --- |
| `StyledButton` | Also `.secondary`, `.plain` and `.destructive` | `button`, `secondaryButton`, `plainButton`, `destructiveButton` |
| `StyledToggle` | A button that stays on | `toggle` |
| `StyledCheckbox` | Also half checked, with `null` | `checkbox`, `checkboxMark`, `checkboxLabel` |
| `StyledRadioGroup` | With any number of `StyledRadio`s in it | `radio`, `radioMark`, `radioLabel` |
| `StyledSwitch` | Can be tapped and dragged | `switchTrack`, `switchThumb`, `switchLabel` |
| `StyledSlider` | Also in steps | `slider`, `sliderFill`, `sliderThumb` |
| `StyledRangeSlider` | With two thumbs | The same |
| `StyledSegmentedButton` | Also `.multiple` | `segmentedButton`, `segment`, `segmentIndicator` |
| `StyledTabBar` | Also vertical, and one that scrolls | `tabBar`, `tab`, `tabIndicator` |
| `StyledNavigationBar` | At the bottom, or as a rail at the side | `navigationBar`, `navigationItem`, `navigationIndicator` |
| `StyledTextField` | Also with several lines, and for passwords | `textField`, `fieldLabel`, `fieldHint`, `fieldHelper` |
| `StyledSelect` | A field that opens a list | `select`, `menu`, `menuItem`, and those of a field |
| `StyledField` | A label and an error for anything else | `fieldLabel`, `fieldHelper` |
| `StyledMenuButton` | A button that opens a menu | `menu`, `menuItem`, and those of a button |
| `StyledPopover` | A button that opens anything | `popover`, and those of a button |
| `StyledTooltip` | Under a mouse, or after a long press | `tooltip` |
| `showStyledDialog` | With anything in it | `dialog` |
| `showStyledAlert` | A question with buttons | `dialog`, `dialogTitle`, and those of a button |
| `showStyledSheet` | From the bottom of the screen | `sheet`, `sheetHandle` |
| `showStyledToast` | A short message | `toast` |
| `StyledAccordion` | Titles that open what is below them | `accordion`, `accordionItem`, `accordionTitle`, `accordionBody` |
| `StyledProgressBar` | Also without a value | `progressBar`, `progressFill` |

The docs of each one have an example, and the [example app](example) shows all of them
in six looks.

### Ask something

```dart
final isSure = await showStyledAlert(
  context: context,
  title: 'Delete this photo?',
  message: 'You cannot undo this.',
  actions: const [
    StyledAlertAction('Cancel', value: false),
    StyledAlertAction('Delete', value: true, isDestructive: true),
  ],
);
```

`showStyledDialog` and `showStyledSheet` are for your own content. They work like
Flutter's `showDialog` and `showModalBottomSheet`: `Navigator.pop(context, value)`
closes them. With `heightFractions: [0.5, 1]`, a sheet opens at half of the height that
there is, and a finger can pull it up to all of it.

### Say something

```dart
showStyledToast(
  context: context,
  message: 'The photo is gone.',
  actionLabel: 'Undo',
  onAction: restore,
);
```

You don't have to put anything around your app for that. The message stays above the
keyboard and above a `StyledNavigationBar`. For anything else at the bottom of a
page, there is `KeepToastsAbove`. Without a mouse, the F6 key goes to the message and
back.

### Forms

A `StyledTextField` works in Flutter's own `Form`. A `RawForm` also gives the focus to
the first field that is wrong, and tells a screen reader about it:

```dart
RawForm(
  key: form, // A GlobalKey<RawFormState>
  onSubmitted: signUp,
  child: Column(
    children: [
      StyledTextField(
        labelText: 'Email',
        hintText: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
        validator: (email) => email!.contains('@') ? null : 'It needs an @.',
        onSaved: (email) => this.email = email,
      ),
      StyledButton(
        onPressed: () => form.currentState!.submit(),
        child: const Text('Sign up'),
      ),
    ],
  ),
)
```

Any other component goes into a `RawFormField`, or into a `FormField` of Flutter. Around
it, a `StyledField` shows the error, and also a label. The form can only give it the
focus if both have the same `focusNode`:

```dart
RawFormField<bool>(
  focusNode: terms, // A FocusNode
  initialValue: false,
  validator: (isAccepted) => isAccepted! ? null : 'Please accept the terms.',
  builder: (field) => StyledField(
    errorText: field.errorText,
    child: StyledCheckbox(
      focusNode: terms,
      value: field.value,
      onChanged: field.didChange,
      label: const Text('I accept the terms'),
    ),
  ),
)
```

## How everything moves

Every part moves from one style to the next as its `motion` says. This also works for
shapes, so a mark can turn into a star:

```dart
StyledCheckbox(
  value: isFavorite,
  onChanged: (isFavorite) => setState(() => this.isFavorite = isFavorite),
  label: const Text('Favorite'),
  markStyle: const Style(
    color: Color(0xFFF59E0B),
    width: 14,
    height: 14,
    shape: CircleBorder(),
    selected: Style(
      shape: StarShapeBorder(corners: 5),
      motion: StyleMotion.spring(bounce: 0.6),
    ),
  ),
)
```

Menus, dialogs, sheets and toasts have a `hidden` style for how they open and close:

```dart
showStyledDialog(
  context: context,
  style: const Style(
    hidden: Style(offset: Offset(0, 80), turns: -0.02, opacity: 0),
    motion: StyleMotion.spring(bounce: 0.3),
  ),
  builder: (context) => const Text('Hello'),
);
```

If somebody has asked their device for less motion, all of this only fades, thumbs are
at their new place at once, and nothing bounces.

## Your own drawings

What a style can't describe, a `StylePainter` can draw. It is told how selected,
hovered or pressed something is right now, from 0 to 1, so it moves with everything
else:

```dart
class Underline extends StylePainter {
  const Underline();

  @override
  void paintOver(Canvas canvas, StyledBox box) {
    super.paintOver(canvas, box);
    final Size(:width, :height) = box.size;
    canvas.drawRect(
      Rect.fromLTWH(0, height - 2, width * box.hovered, 2),
      Paint()..color = const Color(0xFF4F46E5),
    );
  }
}

const theme = StyledThemeData(secondaryButton: Style(painter: Underline()));
```

The last look in the picture above draws its lines like that. Its code is in
[looks.dart](example/lib/looks.dart).

## Good to know

- **It needs nothing around it.** You can use the components in a `MaterialApp`, in a
  `CupertinoApp` and in a `WidgetsApp`, and beside the widgets that you already have.
- **Icons need a name.** A button with only an icon has nothing that a screen reader
  could say. Give it a `semanticLabel`.
- **Fingers get enough space.** On a phone, everything can be tapped in an area of at
  least 40 pixels, even if it looks smaller. For the 48 of Android's guidelines, put a
  `RawTapTargetScope` with `RawTapTargets.material` around your app, and for the 44 of
  iOS, one with `RawTapTargets.cupertino`.
- **Languages.** A screen reader also says things that aren't on the screen, such as
  "Tab 1 of 3". For 30 languages, add `...RawWidgetsLocalizations.delegates` to the
  `localizationsDelegates` of your app, beside those of Flutter, and set its
  `supportedLocales`, for example to `RawWidgetsLocalizations.supportedLocales`.
- **Something is missing?** The components are built on
  [ui_core](https://pub.dev/packages/ui_core), which has many more behaviors without
  any look. Give them one with a
  [StyledContainer](https://pub.dev/packages/animated_styled_widget), as the
  components here do.

## Moving from animated_styled_widget 0.5

The components of that package are here now, with fewer parameters. Instead of
`hoveredStyle`, `pressedStyle`, `trackSelectedStyle` and so on, there is one `style`
with `hovered`, `pressed` and `selected` in it.

| Version 0.5 | Here |
| --- | --- |
| `StyledButton` | `StyledButton` |
| `StyledToggleable` | `StyledToggle` |
| `StyledCheckbox`, `StyledRadio`, `StyledSwitch`, `StyledSlider` | The same. The `StyledRadio`s are in a `StyledRadioGroup` |
| `StyledToggleButtons` | `StyledSegmentedButton` |
| `StyledPopupMenuButton` | `StyledMenuButton` |
| `StyledNavigationBar` | `StyledNavigationBar` |

What has changed in the styles is in the
[README of animated_styled_widget](https://github.com/KevinVan720/animated_styled_widget#moving-from-version-05).
