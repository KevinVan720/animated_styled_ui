import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What the components below a [StyledTheme] look like.
///
/// With only a color, everything that is filled or switched on gets it:
///
/// ```dart
/// const StyledThemeData(accentColor: Color(0xFF4F46E5))
/// ```
///
/// Everything else is a [Style] for one part of a component. The name is that
/// of the component, or of the component and the part: the `style` of all
/// checkboxes is [checkbox], and their `markStyle` is [checkboxMark].
///
/// These styles go on top of the built-in look, and the style of a component
/// goes on top of both. What you leave out fits what you set, so one color is
/// enough:
///
///  * Something that is selected or wrong still looks different, and something
///    disabled has an opacity of 0.4. To change how, use [Style.selected],
///    [Style.error] or [Style.disabled].
///  * Something that is hovered, pressed or focused shows that with any color.
///    What another style has for that only goes with its own colors, so a red
///    button doesn't turn blue under a mouse.
///  * Texts, marks and thumbs can be seen on any color, unless you give them
///    one of their own.
///
/// The sizes below are those of the built-in look, in pixels. A padding of
/// "16 and 8" is 16 at both sides, and 8 at the top and the bottom.
@immutable
class StyledThemeData with Diagnosticable {
  /// Creates a theme. Everything that it leaves out stays as it is.
  const StyledThemeData({
    this.accentColor,
    this.surfaceColor,
    this.errorColor,
    this.cornerRadius,
    this.motion,
    this.button,
    this.secondaryButton,
    this.plainButton,
    this.destructiveButton,
    this.toggle,
    this.checkbox,
    this.checkboxMark,
    this.checkboxLabel,
    this.radio,
    this.radioMark,
    this.radioLabel,
    this.switchTrack,
    this.switchThumb,
    this.switchLabel,
    this.slider,
    this.sliderFill,
    this.sliderThumb,
    this.segmentedButton,
    this.segment,
    this.segmentIndicator,
    this.tabBar,
    this.tab,
    this.tabIndicator,
    this.navigationBar,
    this.navigationItem,
    this.navigationIndicator,
    this.textField,
    this.select,
    this.fieldLabel,
    this.fieldHint,
    this.fieldHelper,
    this.menu,
    this.menuItem,
    this.popover,
    this.tooltip,
    this.dialog,
    this.dialogTitle,
    this.sheet,
    this.sheetHandle,
    this.toast,
    this.accordion,
    this.accordionItem,
    this.accordionTitle,
    this.accordionBody,
    this.progressBar,
    this.progressFill,
  }) : assert(
         cornerRadius == null || cornerRadius >= 0,
         'The corner radius of a theme can not be negative.',
       );

  /// Reads a theme that was saved with [toJson].
  ///
  /// It leaves out every name that it doesn't know, so an app can also read a
  /// theme that was saved with a newer version.
  factory StyledThemeData.fromJson(Map<String, dynamic> json) {
    Color? color(String name) => Style.fromJson({'color': json[name]}).color;
    return StyledThemeData._named(
      accentColor: color('accentColor'),
      surfaceColor: color('surfaceColor'),
      errorColor: color('errorColor'),
      cornerRadius: Style.fromJson({'width': json['cornerRadius']}).width,
      motion: Style.fromJson({'motion': json['motion']}).motion,
      style: (name) => switch (json[name]) {
        final Map<dynamic, dynamic> saved => Style.fromJson(saved),
        _ => null,
      },
    );
  }

  /// Creates a theme with the [style] for each name.
  factory StyledThemeData._named({
    required Color? accentColor,
    required Color? surfaceColor,
    required Color? errorColor,
    required double? cornerRadius,
    required StyleMotion? motion,
    required Style? Function(String name) style,
  }) {
    return StyledThemeData(
      accentColor: accentColor,
      surfaceColor: surfaceColor,
      errorColor: errorColor,
      cornerRadius: cornerRadius,
      motion: motion,
      button: style('button'),
      secondaryButton: style('secondaryButton'),
      plainButton: style('plainButton'),
      destructiveButton: style('destructiveButton'),
      toggle: style('toggle'),
      checkbox: style('checkbox'),
      checkboxMark: style('checkboxMark'),
      checkboxLabel: style('checkboxLabel'),
      radio: style('radio'),
      radioMark: style('radioMark'),
      radioLabel: style('radioLabel'),
      switchTrack: style('switchTrack'),
      switchThumb: style('switchThumb'),
      switchLabel: style('switchLabel'),
      slider: style('slider'),
      sliderFill: style('sliderFill'),
      sliderThumb: style('sliderThumb'),
      segmentedButton: style('segmentedButton'),
      segment: style('segment'),
      segmentIndicator: style('segmentIndicator'),
      tabBar: style('tabBar'),
      tab: style('tab'),
      tabIndicator: style('tabIndicator'),
      navigationBar: style('navigationBar'),
      navigationItem: style('navigationItem'),
      navigationIndicator: style('navigationIndicator'),
      textField: style('textField'),
      select: style('select'),
      fieldLabel: style('fieldLabel'),
      fieldHint: style('fieldHint'),
      fieldHelper: style('fieldHelper'),
      menu: style('menu'),
      menuItem: style('menuItem'),
      popover: style('popover'),
      tooltip: style('tooltip'),
      dialog: style('dialog'),
      dialogTitle: style('dialogTitle'),
      sheet: style('sheet'),
      sheetHandle: style('sheetHandle'),
      toast: style('toast'),
      accordion: style('accordion'),
      accordionItem: style('accordionItem'),
      accordionTitle: style('accordionTitle'),
      accordionBody: style('accordionBody'),
      progressBar: style('progressBar'),
      progressFill: style('progressFill'),
    );
  }

  /// The color of everything that is filled or switched on: buttons, marked
  /// checkboxes, the fill of a slider and so on. Texts on it are black or
  /// white if they would be hard to read otherwise.
  ///
  /// Without one, it is the color of the text around the component.
  final Color? accentColor;

  /// The color of everything that is in front of the page, such as menus and
  /// dialogs.
  ///
  /// Without one, it is white. If the text around a component is light, the
  /// page must be dark, so it is a dark gray.
  final Color? surfaceColor;

  /// The color of an error, red if nothing else is given.
  final Color? errorColor;

  /// How round the corners of buttons and fields are, 8 pixels if nothing else
  /// is given. With [double.infinity], they are as round as possible.
  ///
  /// The box of a checkbox and the items of a menu get a little less, and
  /// menus, dialogs, sheets and messages a little more.
  ///
  /// What has round ends keeps them: radio buttons, switches, sliders and
  /// progress bars. For those, use a [Style.shape].
  final double? cornerRadius;

  /// How everything moves that has no [Style.motion] of its own.
  ///
  /// Without one, a component answers within a fifth of a second.
  final StyleMotion? motion;

  /// The look of a `StyledButton`, and of the button that opens a menu or a
  /// popover. It is at least 40 high, with a padding of 16 and 8.
  final Style? button;

  /// The look of a `StyledButton.secondary`, which is also in alerts and in
  /// short messages. It has the shape, the size and the font of a [button], so
  /// this is mostly about its colors.
  final Style? secondaryButton;

  /// The look of a `StyledButton.plain`. It has the form of a [button], too.
  final Style? plainButton;

  /// The look of a `StyledButton.destructive`, which is also in alerts. It has
  /// the form of a [button], too, and usually the [errorColor].
  final Style? destructiveButton;

  /// The look of a `StyledToggle`. It has the size of a [button], and a border.
  final Style? toggle;

  /// The look of the box of a `StyledCheckbox`, 20 by 20.
  ///
  /// If you give it a border, it also has that while it is marked, unless you
  /// add another one in [Style.selected].
  final Style? checkbox;

  /// The look of the mark in a `StyledCheckbox`, 12 by 12.
  final Style? checkboxMark;

  /// The look of the label beside a `StyledCheckbox`. Its padding is the space
  /// between the two, which is 10.
  final Style? checkboxLabel;

  /// The look of the circle of a `StyledRadio`, 20 by 20. For its border, the
  /// same goes as for a [checkbox].
  final Style? radio;

  /// The look of the dot in a `StyledRadio`, 8 by 8.
  final Style? radioMark;

  /// The look of the label beside a `StyledRadio`. Its padding is the space
  /// between the two, which is 10.
  final Style? radioLabel;

  /// The look of the track of a `StyledSwitch`, which is its `style`. (Dart
  /// doesn't allow the name `switch`.)
  ///
  /// It is 44 wide and 26 high, with a padding of 3 around the thumb.
  final Style? switchTrack;

  /// The look of the thumb of a `StyledSwitch`, 20 by 20. While it is pressed,
  /// it is 25 wide.
  final Style? switchThumb;

  /// The look of the label beside a `StyledSwitch`. Its padding is the space
  /// between the two, which is 12.
  final Style? switchLabel;

  /// The look of the track of a `StyledSlider` and a `StyledRangeSlider`, 4
  /// high.
  final Style? slider;

  /// The look of the part of a slider that is chosen. It is as high as the
  /// track.
  final Style? sliderFill;

  /// The look of the thumbs of a slider, 20 by 20.
  final Style? sliderThumb;

  /// The look of the box around the segments of a `StyledSegmentedButton`, with
  /// a padding of 3.
  final Style? segmentedButton;

  /// The look of each segment. It is at least 34 high, with a padding of 14 and
  /// 6.
  final Style? segment;

  /// The look of what moves behind the chosen segment. It is as large as that.
  final Style? segmentIndicator;

  /// The look of the box around the tabs of a `StyledTabBar`.
  final Style? tabBar;

  /// The look of each tab. It is at least 44 high, with a padding of 14 and 8.
  final Style? tab;

  /// The look of what moves along with the chosen tab, a line of 2.5.
  final Style? tabIndicator;

  /// The look of a `StyledNavigationBar`, with a padding of 6.
  final Style? navigationBar;

  /// The look of each of its items. It is at least 52 high, with a padding of 2
  /// and 5, or of 6 and 5 in a column.
  final Style? navigationItem;

  /// The look of what moves behind the chosen item. It is as large as that.
  final Style? navigationIndicator;

  /// The look of the box of a `StyledTextField`. It is at least 40 high, with a
  /// padding of 12 and 8.
  final Style? textField;

  /// The look of a `StyledSelect` while it is closed. It has the size of a
  /// [textField], and its list is a [menu].
  final Style? select;

  /// The look of the label above a field, with a font size of 13. Its padding
  /// is the space between the two, which is 6.
  final Style? fieldLabel;

  /// The look of the hint in an empty field.
  final Style? fieldHint;

  /// The look of the text below a field, which is a help or an error, with a
  /// font size of 12.5. For an error, it is in the state [WidgetState.error].
  final Style? fieldHelper;

  /// The look of the box around the items of a menu or a select, with a padding
  /// of 4. If there are many, a [Style.maxHeight] keeps it small.
  final Style? menu;

  /// The look of each of these items. It is at least 36 high, and 40 on a
  /// phone, with a padding of 8 and 6.
  final Style? menuItem;

  /// The look of what a `StyledPopover` opens, with a padding of 16.
  final Style? popover;

  /// The look of a `StyledTooltip`. It is at most 260 wide, with a padding of
  /// 10 and 6, and a font size of 13.
  final Style? tooltip;

  /// The look of a dialog. It is 280 to 440 wide, with a padding of 24, and at
  /// least 24 away from the edges of the screen.
  final Style? dialog;

  /// The look of the title of an alert, with a font size of 18.
  final Style? dialogTitle;

  /// The look of a sheet that comes from the bottom of the screen. It is at
  /// most 640 wide, with a padding of 24, and 8 at the top.
  final Style? sheet;

  /// The look of what a finger pulls at the top of a sheet, 36 wide and 4 high.
  final Style? sheetHandle;

  /// The look of a short message. It is at least 48 high and at most 480 wide,
  /// with a padding of 16 and 8.
  final Style? toast;

  /// The look of the box around a `StyledAccordion`.
  final Style? accordion;

  /// The look of the box around each title and what is below it.
  final Style? accordionItem;

  /// The look of the titles. They are at least 48 high, with a padding of 12
  /// and 8.
  final Style? accordionTitle;

  /// The look of what is below an open title. It has a padding of 12, and 16 at
  /// the bottom.
  final Style? accordionBody;

  /// The look of a `StyledProgressBar`, 6 high.
  final Style? progressBar;

  /// The look of the part of it that is done. It is as high as the bar.
  final Style? progressFill;

  /// All styles with their names.
  Map<String, Style?> get _styles => {
    'button': button,
    'secondaryButton': secondaryButton,
    'plainButton': plainButton,
    'destructiveButton': destructiveButton,
    'toggle': toggle,
    'checkbox': checkbox,
    'checkboxMark': checkboxMark,
    'checkboxLabel': checkboxLabel,
    'radio': radio,
    'radioMark': radioMark,
    'radioLabel': radioLabel,
    'switchTrack': switchTrack,
    'switchThumb': switchThumb,
    'switchLabel': switchLabel,
    'slider': slider,
    'sliderFill': sliderFill,
    'sliderThumb': sliderThumb,
    'segmentedButton': segmentedButton,
    'segment': segment,
    'segmentIndicator': segmentIndicator,
    'tabBar': tabBar,
    'tab': tab,
    'tabIndicator': tabIndicator,
    'navigationBar': navigationBar,
    'navigationItem': navigationItem,
    'navigationIndicator': navigationIndicator,
    'textField': textField,
    'select': select,
    'fieldLabel': fieldLabel,
    'fieldHint': fieldHint,
    'fieldHelper': fieldHelper,
    'menu': menu,
    'menuItem': menuItem,
    'popover': popover,
    'tooltip': tooltip,
    'dialog': dialog,
    'dialogTitle': dialogTitle,
    'sheet': sheet,
    'sheetHandle': sheetHandle,
    'toast': toast,
    'accordion': accordion,
    'accordionItem': accordionItem,
    'accordionTitle': accordionTitle,
    'accordionBody': accordionBody,
    'progressBar': progressBar,
    'progressFill': progressFill,
  };

  /// The theme as a map that can be encoded as JSON. To read it, use
  /// [StyledThemeData.fromJson].
  ///
  /// What a [Style.toJson] can't save is left out, such as a painter.
  Map<String, dynamic> toJson() {
    Object? color(Color? color) => Style(color: color).toJson()['color'];
    return {
      'accentColor': ?color(accentColor),
      'surfaceColor': ?color(surfaceColor),
      'errorColor': ?color(errorColor),
      'cornerRadius': ?Style(width: cornerRadius).toJson()['width'],
      'motion': ?Style(motion: motion).toJson()['motion'],
      for (final MapEntry(key: name, value: style) in _styles.entries)
        name: ?style?.toJson(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StyledThemeData &&
          other.accentColor == accentColor &&
          other.surfaceColor == surfaceColor &&
          other.errorColor == errorColor &&
          other.cornerRadius == cornerRadius &&
          other.motion == motion &&
          mapEquals(other._styles, _styles);

  @override
  int get hashCode => Object.hash(
    accentColor,
    surfaceColor,
    errorColor,
    cornerRadius,
    motion,
    Object.hashAll(_styles.values),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ColorProperty('accentColor', accentColor, defaultValue: null))
      ..add(ColorProperty('surfaceColor', surfaceColor, defaultValue: null))
      ..add(ColorProperty('errorColor', errorColor, defaultValue: null))
      ..add(DoubleProperty('cornerRadius', cornerRadius, defaultValue: null))
      ..add(
        DiagnosticsProperty<StyleMotion>('motion', motion, defaultValue: null),
      );
    for (final MapEntry(key: name, value: style) in _styles.entries) {
      properties.add(
        DiagnosticsProperty<Style>(name, style, defaultValue: null),
      );
    }
  }
}

/// Gives all components below it a look.
///
/// ```dart
/// StyledTheme(
///   data: const StyledThemeData(
///     accentColor: Color(0xFF4F46E5),
///     button: Style(shape: StadiumBorder()),
///   ),
///   child: page,
/// )
/// ```
///
/// A theme in another one only has to say what is different: it goes on top of
/// the outer one.
///
/// If the [data] changes, for example from a light to a dark look, all
/// components move to their new styles.
class StyledTheme extends StatelessWidget {
  /// Creates a theme for everything in the [child].
  const StyledTheme({super.key, required this.data, required this.child});

  /// What the components look like.
  final StyledThemeData data;

  /// The part of the app that this is about.
  final Widget child;

  /// All themes around this [context] in one, for widgets of your own:
  ///
  /// ```dart
  /// final theme = StyledTheme.of(context);
  /// return Divider(color: theme.accentColor);
  /// ```
  ///
  /// The colors, the corner radius and the motion are never null. What no theme
  /// has set is what the components use here.
  static StyledThemeData of(BuildContext context) {
    final base = BaseLook.of(context);
    final all = [for (final theme in allOf(context)) theme._styles];
    return StyledThemeData._named(
      accentColor: base.accent,
      surfaceColor: base.surface,
      errorColor: base.error,
      cornerRadius: base.radius,
      motion: base.motion,
      style: (name) {
        Style? result;
        for (final styles in all) {
          if (styles[name] case final style?) {
            result = result?.merge(style) ?? style;
          }
        }
        return result;
      },
    );
  }

  /// All themes around this [context], from the outermost to the closest one.
  static List<StyledThemeData> allOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AllThemes>()?.themes ??
      const [];

  @override
  Widget build(BuildContext context) =>
      AllThemes(themes: [...allOf(context), data], child: child);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<StyledThemeData>('data', data));
  }
}

/// This is an [InheritedTheme], so that menus and dialogs look like the page
/// that opens them.
class AllThemes extends InheritedTheme {
  /// Creates the themes for everything in the [child].
  const AllThemes({super.key, required this.themes, required super.child});

  /// The themes, from the outermost to the closest one.
  final List<StyledThemeData> themes;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      AllThemes(themes: themes, child: child);

  @override
  bool updateShouldNotify(AllThemes oldWidget) =>
      !listEquals(themes, oldWidget.themes);
}
