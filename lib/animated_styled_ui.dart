/// Ready-made components that only need styles.
///
/// Every component works without any style. With a `StyledTheme`, or with the
/// `Style` of a single component, you make it your own. Whatever changes, it
/// moves there smoothly.
library;

// The names in `hide` are only there for old code.
export 'package:animated_styled_widget/animated_styled_widget.dart'
    hide DynamicBorderRadius, DynamicRadius, Length, MorphMethod;
export 'package:ui_core/ui_core.dart'
    show
        DefaultRawWidgetsLocalizations,
        RawForm,
        RawFormField,
        RawFormState,
        RawMotionMode,
        RawMotionScope,
        RawPopoverAlign,
        RawPopoverPlacement,
        RawPopoverSide,
        RawRangeValues,
        RawTapTargetScope,
        RawTapTargets,
        RawToastClosedReason,
        RawWidgetsLocalizations;

export 'src/accordion.dart' show StyledAccordion, StyledAccordionItem;
export 'src/button.dart' show StyledButton, StyledToggle;
export 'src/checkbox.dart' show StyledCheckbox;
export 'src/dialog.dart'
    show StyledAlertAction, showStyledAlert, showStyledDialog;
export 'src/field.dart' show StyledField;
export 'src/keep_toasts_above.dart' show KeepToastsAbove;
export 'src/marks.dart' show CheckShape;
export 'src/menu_button.dart' show StyledMenuButton, StyledMenuItem;
export 'src/popover.dart' show StyledPopover;
export 'src/progress_bar.dart' show StyledProgressBar;
export 'src/radio.dart' show StyledRadio, StyledRadioGroup;
export 'src/segmented_button.dart' show StyledSegmentedButton;
export 'src/select.dart' show StyledSelect;
export 'src/sheet.dart' show showStyledSheet;
export 'src/slider.dart' show StyledRangeSlider, StyledSlider;
export 'src/switch.dart' show StyledSwitch;
export 'src/tab_bar.dart' show StyledNavigationBar, StyledTab, StyledTabBar;
export 'src/text_field.dart' show StyledTextField;
export 'src/theme.dart' show StyledTheme, StyledThemeData;
export 'src/toast.dart' show StyledToastController, showStyledToast;
export 'src/tooltip.dart' show StyledTooltip;
