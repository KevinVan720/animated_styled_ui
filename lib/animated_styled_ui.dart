/// The components of an app, which only need styles.
///
/// Every component works without any style. With a `StyledTheme`, or with the
/// `Style` of a single component, you make it your own. Whatever changes, it
/// moves there smoothly.
library;

// The names in `hide` are only there for old code.
export 'package:animated_styled_widget/animated_styled_widget.dart'
    hide DynamicBorderRadius, DynamicRadius, Length, MorphMethod;
// Some parameters are of these types. Flutter's widgets don't export them.
export 'package:flutter/services.dart'
    show
        FilteringTextInputFormatter,
        LogicalKeyboardKey,
        TextCapitalization,
        TextInputAction,
        TextInputFormatter;
export 'package:ui_core/ui_core.dart'
    show
        DefaultRawWidgetsLocalizations,
        RawBoardColumn,
        RawBoardMove,
        RawBoardPlace,
        RawBranchBackBehavior,
        RawCarouselController,
        RawChartValueFormat,
        RawChatMessage,
        RawChatRunPosition,
        RawChatStatus,
        RawCodeLine,
        RawConfirmCallback,
        RawConfirmErrorCallback,
        RawDateRange,
        RawDensity,
        RawForm,
        RawFormField,
        RawFormState,
        RawGlyph,
        RawGlyphs,
        RawLineChange,
        RawMention,
        RawMentionOption,
        RawMentionTrigger,
        RawMentionsController,
        RawMeterPart,
        RawMotionMode,
        RawMotionScope,
        RawPopoverAlign,
        RawPopoverPlacement,
        RawPopoverSide,
        RawRangeValues,
        RawTapTargetScope,
        RawTapTargets,
        RawTimeOfDay,
        RawToastClosedReason,
        RawViewerImage,
        RawWidgetsLocalizations,
        RawWorkState;

// The whole app
export 'src/components/app.dart' show StyledApp;
export 'src/components/app_bar.dart' show StyledAppBar;
export 'src/components/app_shell.dart' show StyledAppShell, StyledShellAction;
export 'src/components/host.dart' show StyledHost;
export 'src/components/image_viewer.dart' show showStyledImageViewer;
export 'src/components/page_route.dart' show StyledPage, StyledPageRoute;
export 'src/components/scaffold.dart' show StyledScaffold;
export 'src/glyphs.dart' show StyledGlyph;
export 'src/theme.dart' show StyledTheme, StyledThemeData;
export 'src/tone.dart' show StyledTone;

// Actions
export 'src/components/button.dart' show StyledButton, StyledToggle;
export 'src/components/button_group.dart'
    show StyledButtonGroup, StyledButtonGroupItem;
export 'src/components/hold_to_confirm.dart' show StyledHoldToConfirm;
export 'src/components/icon_button.dart' show StyledIconButton;
export 'src/components/kbd.dart' show StyledKbd;
export 'src/components/link.dart' show StyledLink;
export 'src/components/slide_to_confirm.dart' show StyledSlideToConfirm;
export 'src/components/split_button.dart' show StyledSplitButton;
export 'src/components/thumbnail.dart' show StyledThumbnail;
export 'src/components/toggle_group.dart' show StyledToggleGroup;
export 'src/components/toolbar.dart' show StyledToolbar;

// Inputs
export 'src/components/calendar.dart' show StyledCalendar;
export 'src/components/checkbox.dart' show StyledCheckbox;
export 'src/components/checkbox_group.dart' show StyledCheckboxGroup;
export 'src/components/chip.dart' show StyledChip, StyledChipGroup;
export 'src/components/color_picker.dart' show StyledColorPicker;
export 'src/components/combobox.dart' show StyledCombobox;
export 'src/components/date_picker.dart' show StyledDatePicker;
export 'src/components/date_range_picker.dart' show StyledDateRangePicker;
export 'src/components/date_time_picker.dart' show StyledDateTimePicker;
export 'src/components/dial_picker.dart' show StyledDialPicker;
export 'src/components/field.dart' show StyledField;
export 'src/components/file_upload.dart'
    show StyledFileUpload, StyledUploadFile;
export 'src/components/multi_select.dart' show StyledMultiSelect;
export 'src/components/number_field.dart' show StyledNumberField;
export 'src/components/otp_field.dart' show StyledOtpField;
export 'src/components/password_field.dart' show StyledPasswordField;
export 'src/components/radio.dart' show StyledRadio, StyledRadioGroup;
export 'src/components/rating.dart' show StyledRating;
export 'src/components/ruler_picker.dart' show StyledRulerPicker;
export 'src/components/search_field.dart' show StyledSearchField;
export 'src/components/segmented_button.dart' show StyledSegmentedButton;
export 'src/components/select.dart' show StyledSelect;
export 'src/components/slider.dart' show StyledRangeSlider, StyledSlider;
export 'src/components/switch.dart' show StyledSwitch;
export 'src/components/text_field.dart' show StyledTextField;
export 'src/components/time_picker.dart' show StyledTimePicker;
export 'src/components/wheel_picker.dart' show StyledWheelPicker;
export 'src/dashed_border.dart' show DashedBorder;
export 'src/marks.dart' show CheckShape;

// Navigation
export 'src/components/board.dart' show StyledBoard;
export 'src/components/breadcrumb.dart' show StyledBreadcrumb, StyledCrumb;
export 'src/components/command_palette.dart'
    show
        StyledCommand,
        StyledCommandPalette,
        StyledCommandShortcut,
        showStyledCommandPalette;
export 'src/components/mentions.dart' show StyledMentions;
export 'src/components/menu_bar.dart' show StyledMenu, StyledMenuBar;
export 'src/components/navigation_bar.dart'
    show StyledDestination, StyledNavigationBar, StyledNavigationRail;
export 'src/components/navigation_drawer.dart'
    show StyledNavigationDrawer, StyledNavigationSection;
export 'src/components/page_dots.dart' show StyledPageDots;
export 'src/components/pagination.dart' show StyledPagination;
export 'src/components/step_progress.dart' show StyledStep, StyledStepProgress;
export 'src/components/tab_bar.dart' show StyledTab, StyledTabBar;

// Containers
export 'src/components/accordion.dart' show StyledAccordion;
export 'src/components/avatar.dart' show StyledAvatar, StyledAvatarGroup;
export 'src/components/badge.dart' show StyledBadge;
export 'src/components/card.dart' show StyledCard;
export 'src/components/carousel.dart' show StyledCarousel;
export 'src/components/data_table.dart'
    show StyledDataColumn, StyledDataSort, StyledDataTable;
export 'src/components/description_list.dart'
    show StyledDescription, StyledDescriptionList;
export 'src/components/disclosure.dart' show StyledDisclosure;
export 'src/components/empty_state.dart' show StyledEmptyState;
export 'src/components/list_section.dart' show StyledListSection;
export 'src/components/list_tile.dart' show StyledListTile;
export 'src/components/media.dart' show StyledMedia;
export 'src/components/message_bubble.dart' show StyledMessageBubble;
export 'src/components/reorderable_list.dart' show StyledReorderableList;
export 'src/components/scroll_area.dart' show StyledScrollArea;
export 'src/components/scroll_behavior.dart' show StyledScrollBehavior;
export 'src/components/section_header.dart' show StyledSectionHeader;
export 'src/components/separator.dart' show StyledSeparator;
export 'src/components/split_view.dart' show StyledSplitView;
export 'src/components/swipe_actions.dart'
    show StyledSwipeAction, StyledSwipeActions;
export 'src/components/table.dart' show StyledTable, StyledTableColumn;
export 'src/components/tag.dart' show StyledTag;
export 'src/components/timeline.dart' show StyledTimeline, StyledTimelineEntry;
export 'src/components/tree.dart' show StyledTree;

// Overlays
export 'src/components/action_sheet.dart' show showStyledActionSheet;
export 'src/components/context_menu.dart' show StyledContextMenu;
export 'src/components/dialog.dart'
    show StyledAlertAction, showStyledAlert, showStyledDialog;
export 'src/components/hover_card.dart' show StyledHoverCard;
export 'src/components/menu_button.dart'
    show StyledMenuButton, StyledMenuItem, StyledPopupButtonBuilder;
export 'src/components/popover.dart' show StyledPopover;
export 'src/components/sheet.dart' show showStyledBottomSheet;
export 'src/components/side_sheet.dart' show showStyledSideSheet;
export 'src/components/tooltip.dart' show StyledTooltip;
export 'src/components/tour.dart' show StyledTour, StyledTourStep;

// Feedback
export 'src/components/banner.dart' show StyledBanner;
export 'src/components/meter.dart' show StyledMeter;
export 'src/components/progress_bar.dart' show StyledProgressBar;
export 'src/components/progress_ring.dart' show StyledProgressRing;
export 'src/components/refresh_indicator.dart'
    show StyledRefreshIndicator, StyledRefreshIndicatorState;
export 'src/components/skeleton.dart' show StyledSkeleton;
export 'src/components/status_view.dart' show StyledStatusView;
export 'src/components/toast.dart'
    show StyledToastController, StyledToaster, showStyledToast;
export 'src/keep_toasts_above.dart' show KeepToastsAbove;

// Charts
export 'src/chart_series.dart' show StyledChartSeries;
export 'src/components/area_chart.dart' show StyledAreaChart;
export 'src/components/bar_chart.dart' show StyledBarChart;
export 'src/components/gauge.dart' show StyledGauge;
export 'src/components/heatmap.dart' show StyledHeatmap;
export 'src/components/line_chart.dart' show StyledLineChart;
export 'src/components/pie_chart.dart' show StyledPieChart, StyledPieSlice;
export 'src/components/scatter_chart.dart'
    show StyledChartPoint, StyledScatterChart, StyledScatterSeries;
export 'src/components/sparkline.dart' show StyledSparkline;
export 'src/components/stat.dart' show StyledStat;

// Chats, and what changes
export 'src/components/animated_rows.dart' show StyledAnimatedRows;
export 'src/components/arriving_text.dart' show StyledArrivingText;
export 'src/components/code_block.dart' show StyledCodeBlock;
export 'src/components/counter.dart' show StyledCounter;
export 'src/components/follow_end.dart' show StyledFollowEnd;
export 'src/components/sound_bars.dart' show StyledSoundBars;
export 'src/components/swap.dart' show StyledSwap;
export 'src/components/work_mark.dart' show StyledWorkMark;
