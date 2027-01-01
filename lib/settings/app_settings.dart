import 'package:material_ui/material_ui.dart';
import 'package:tasukami/catppuccin.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami/repetitions.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/stats/stats.dart';
import 'package:tasukami/style/custom_style.dart';
import 'package:tasukami_core/tasukami_core.dart' show TaskSorting;

enum TaskLayout { compact, detailed }

enum AddTasksWith { quickPanel, taskForm }

/// How many lines a text of a task takes.
enum TextLines { three, one, all }

/// The order of projects and contexts.
enum FilterOrder { dragging, alphabetical, mostTasks }

enum TagOrder { dragging, alphabetical, mostTasks }

/// Where completed tasks are shown.
enum DoneTasks { section, archiveView }

/// When completed tasks are archived without the user.
enum AutoArchive {
  never(null),
  nextDay(1),
  week(7),
  month(30);

  /// How many days after completion, or `null` if it is off.
  final int? days;

  const AutoArchive(this.days);
}

enum SyncMode { automatically, whenOpened, manually }

/// How long changes of tasks wait until they are sent.
enum SyncInterval {
  seconds(Duration(seconds: 5)),
  fiveMinutes(Duration(minutes: 5)),
  fifteenMinutes(Duration(minutes: 15)),
  hour(Duration(hours: 1));

  final Duration duration;

  const SyncInterval(this.duration);
}

enum FutureTasks { hidden, pale, normal }

enum OverdueTasks { sectionWithButton, section, byDate }

/// Where tasks without time are in the schedule of a day.
enum UntimedTasks { last, first }

enum PeriodSwitch { buttons, menu }

/// An action of a gesture on a task.
enum TaskGesture {
  complete(Icons.pets),
  editText(Icons.edit_outlined),
  openForm(Icons.tune),
  openMenu(Icons.more_horiz),
  select(Icons.check_box_outlined),
  delete(Icons.delete_outline),
  nothing(Icons.block);

  final IconData icon;

  const TaskGesture(this.icon);

  String label(Texts texts) => switch (this) {
    complete => texts.gestureComplete,
    editText => texts.gestureEditText,
    openForm => texts.gestureOpenForm,
    openMenu => texts.gestureOpenMenu,
    select => texts.gestureSelect,
    delete => texts.gestureDelete,
    nothing => texts.gestureNothing,
  };
}

enum CompletionEffectKind { calm, celebration, none }

/// Where colors of the application come from.
enum StyleKind { catppuccin, colors, text }

enum DarkPalette {
  mocha(Palette.mocha),
  macchiato(Palette.macchiato),
  frappe(Palette.frappe);

  final Palette palette;

  const DarkPalette(this.palette);
}

/// How time is shown and chosen. In TODO.txt it is always "HH:mm".
enum TimeFormat { twelveHours, twentyFourHours }

/// The size of all texts, compared with the one in the system.
enum TextSize {
  small(0.9),
  normal(1),
  large(1.2),
  extraLarge(1.4);

  final double scale;

  const TextSize(this.scale);
}

enum TabLabels { open, all, none }

/// Settings that are used only in this application. Those that are common with
/// `tasu` are in config.toml.
abstract final class AppSettings {
  static final taskLayout = ChoiceSetting(
    'task_layout',
    TaskLayout.compact,
    title: (texts) => texts.taskLayout,
    labels: {
      TaskLayout.compact: (texts) => texts.taskLayoutCompact,
      TaskLayout.detailed: (texts) => texts.taskLayoutDetailed,
    },
  );

  static final addTasksWith = ChoiceSetting(
    'add_tasks_with',
    AddTasksWith.quickPanel,
    title: (texts) => texts.addTasksWith,
    labels: {
      AddTasksWith.quickPanel: (texts) => texts.quickPanel,
      AddTasksWith.taskForm: (texts) => texts.taskForm,
    },
  );

  static final textLines = ChoiceSetting(
    'text_lines',
    TextLines.three,
    title: (texts) => texts.textLines,
    labels: {
      TextLines.three: (texts) => texts.textLinesThree,
      TextLines.one: (texts) => texts.textLinesOne,
      TextLines.all: (texts) => texts.textLinesAll,
    },
  );

  static final theme = ChoiceSetting(
    'theme_mode',
    ThemeMode.system,
    title: (texts) => texts.theme,
    labels: {
      ThemeMode.system: (texts) => texts.themeSystem,
      ThemeMode.light: (texts) => texts.themeLight,
      ThemeMode.dark: (texts) => texts.themeDark,
    },
  );

  static final textSize = ChoiceSetting(
    'text_size',
    TextSize.normal,
    title: (texts) => texts.textSize,
    labels: {
      TextSize.small: (texts) => texts.textSizeSmall,
      TextSize.normal: (texts) => texts.textSizeDefault,
      TextSize.large: (texts) => texts.textSizeLarge,
      TextSize.extraLarge: (texts) => texts.textSizeExtraLarge,
    },
  );

  static final timeFormat = ChoiceSetting(
    'time_format',
    TimeFormat.twelveHours,
    title: (texts) => texts.timeFormat,
    labels: {
      TimeFormat.twelveHours: (texts) => texts.timeFormatTwelve,
      TimeFormat.twentyFourHours: (texts) => texts.timeFormatTwentyFour,
    },
  );

  static final showCat = SwitchSetting(
    'show_cat',
    true,
    title: (texts) => texts.showCat,
  );

  static final tabLabels = ChoiceSetting(
    'tab_labels',
    TabLabels.open,
    title: (texts) => texts.tabLabels,
    labels: {
      TabLabels.open: (texts) => texts.tabLabelsOpen,
      TabLabels.all: (texts) => texts.tabLabelsAll,
      TabLabels.none: (texts) => texts.tabLabelsNone,
    },
  );

  /// Is changed with a button above the list, so it is not in a menu.
  static final sorting = ChoiceSetting(
    'sorting',
    TaskSorting.due,
    title: (texts) => texts.sort,
    labels: {
      TaskSorting.due: (texts) => texts.sortDue,
      TaskSorting.time: (texts) => texts.sortTime,
      TaskSorting.priority: (texts) => texts.sortPriority,
      TaskSorting.project: (texts) => texts.sortProject,
      TaskSorting.context: (texts) => texts.sortContext,
      TaskSorting.text: (texts) => texts.sortText,
      TaskSorting.created: (texts) => texts.sortCreated,
      TaskSorting.start: (texts) => texts.sortStart,
      TaskSorting.file: (texts) => texts.sortFile,
    },
  );

  static final doneTasks = ChoiceSetting(
    'done_tasks',
    DoneTasks.section,
    title: (texts) => texts.doneTasks,
    labels: {
      DoneTasks.section: (texts) => texts.doneTasksSection,
      DoneTasks.archiveView: (texts) => texts.doneTasksArchive,
    },
  );

  static final autoArchive = ChoiceSetting(
    'auto_archive',
    AutoArchive.never,
    title: (texts) => texts.autoArchive,
    help: (texts) => texts.autoArchiveHelp,
    labels: {
      AutoArchive.never: (texts) => texts.autoArchiveNever,
      AutoArchive.nextDay: (texts) => texts.autoArchiveNextDay,
      AutoArchive.week: (texts) => texts.autoArchiveWeek,
      AutoArchive.month: (texts) => texts.autoArchiveMonth,
    },
  );

  static final futureTasks = ChoiceSetting(
    'future_tasks',
    FutureTasks.hidden,
    title: (texts) => texts.futureTasks,
    help: (texts) => texts.futureTasksHelp,
    labels: {
      FutureTasks.hidden: (texts) => texts.futureHidden,
      FutureTasks.pale: (texts) => texts.futurePale,
      FutureTasks.normal: (texts) => texts.futureNormal,
    },
  );

  static final overdueTasks = ChoiceSetting(
    'overdue_tasks',
    OverdueTasks.sectionWithButton,
    title: (texts) => texts.overdueTasks,
    labels: {
      OverdueTasks.sectionWithButton: (texts) => texts.overdueSectionWithButton,
      OverdueTasks.section: (texts) => texts.overdueSection,
      OverdueTasks.byDate: (texts) => texts.overdueByDate,
    },
  );

  static final filterOrder = ChoiceSetting(
    'filter_order',
    FilterOrder.dragging,
    title: (texts) => texts.filterOrder,
    help: (texts) => texts.filterOrderHelp,
    labels: {
      FilterOrder.dragging: (texts) => texts.filterOrderDragging,
      FilterOrder.alphabetical: (texts) => texts.tagOrderAlphabetical,
      FilterOrder.mostTasks: (texts) => texts.tagOrderMostTasks,
    },
  );

  static final tagOrder = ChoiceSetting(
    'tag_order',
    TagOrder.dragging,
    title: (texts) => texts.tagOrder,
    help: (texts) => texts.tagOrderHelp,
    labels: {
      TagOrder.dragging: (texts) => texts.filterOrderDragging,
      TagOrder.alphabetical: (texts) => texts.tagOrderAlphabetical,
      TagOrder.mostTasks: (texts) => texts.tagOrderMostTasks,
    },
  );

  static final showTagCounts = SwitchSetting(
    'show_tag_counts',
    true,
    title: (texts) => texts.showTagCounts,
  );

  static final syncMode = ChoiceSetting(
    'sync_mode',
    SyncMode.automatically,
    title: (texts) => texts.syncMode,
    labels: {
      SyncMode.automatically: (texts) => texts.syncAutomatically,
      SyncMode.whenOpened: (texts) => texts.syncWhenOpened,
      SyncMode.manually: (texts) => texts.syncManually,
    },
  );

  static final syncInterval = ChoiceSetting(
    'sync_interval',
    SyncInterval.fifteenMinutes,
    title: (texts) => texts.syncInterval,
    help: (texts) => texts.syncIntervalHelp,
    labels: {
      SyncInterval.seconds: (texts) => texts.syncIntervalSeconds,
      SyncInterval.fiveMinutes: (texts) => texts.syncIntervalFiveMinutes,
      SyncInterval.fifteenMinutes: (texts) => texts.syncIntervalFifteenMinutes,
      SyncInterval.hour: (texts) => texts.syncIntervalHour,
    },
  );

  static final commitMessage = LineSetting(
    'commit_message',
    'Sync update',
    prefix: 'chore(tasukami): ',
    title: (texts) => texts.commitMessage,
    help: (texts) => texts.commitMessageHelp,
  );

  static final showFilterButton = SwitchSetting(
    'show_filter_button',
    true,
    title: (texts) => texts.showFilterButton,
    help: (texts) => texts.showFilterButtonHelp,
  );

  static final rememberFilter = SwitchSetting(
    'remember_filter',
    true,
    title: (texts) => texts.rememberFilter,
    help: (texts) => texts.rememberFilterHelp,
  );

  static final undoMessages = SwitchSetting(
    'undo_messages',
    true,
    title: (texts) => texts.undoMessages,
    help: (texts) => texts.undoMessagesHelp,
  );

  static final keepSelection = SwitchSetting(
    'keep_selection',
    true,
    title: (texts) => texts.keepSelection,
    help: (texts) => texts.keepSelectionHelp,
  );

  static final completionEffect = ChoiceSetting(
    'completion_effect',
    CompletionEffectKind.calm,
    title: (texts) => texts.completionEffect,
    labels: {
      CompletionEffectKind.calm: (texts) => texts.completionCalm,
      CompletionEffectKind.celebration: (texts) => texts.completionCelebration,
      CompletionEffectKind.none: (texts) => texts.completionNone,
    },
  );

  static final adaptToWidth = SwitchSetting(
    'adapt_to_width',
    true,
    title: (texts) => texts.adaptToWidth,
    help: (texts) => texts.adaptToWidthHelp,
  );

  /// Is changed only in the calendar itself.
  static final calendarPeriod = ChoiceSetting(
    'calendar_period',
    PeriodKind.month,
    title: (texts) => texts.period,
    labels: {
      PeriodKind.month: (texts) => texts.month,
      PeriodKind.week: (texts) => texts.week,
      PeriodKind.day: (texts) => texts.day,
    },
  );

  static final showStarts = SwitchSetting(
    'show_starts',
    false,
    title: (texts) => texts.showStarts,
    help: (texts) => texts.showStartsHelp,
  );

  static final showRepetitions = SwitchSetting(
    'show_repetitions',
    true,
    title: (texts) => texts.showRepetitions,
    help: (texts) => texts.showRepetitionsHelp,
  );

  static final untimedTasks = ChoiceSetting(
    'untimed_tasks',
    UntimedTasks.last,
    title: (texts) => texts.untimedTasks,
    labels: {
      UntimedTasks.last: (texts) => texts.untimedTasksLast,
      UntimedTasks.first: (texts) => texts.untimedTasksFirst,
    },
  );

  static final periodSwitch = ChoiceSetting(
    'period_switch',
    PeriodSwitch.buttons,
    title: (texts) => texts.periodSwitch,
    labels: {
      PeriodSwitch.buttons: (texts) => texts.periodSwitchButtons,
      PeriodSwitch.menu: (texts) => texts.periodSwitchMenu,
    },
  );

  static final pullPeriod = SwitchSetting(
    'pull_period',
    false,
    title: (texts) => texts.pullPeriod,
    help: (texts) => texts.pullPeriodHelp,
  );

  /// Is changed only on the page with statistics.
  static final statsPeriod = ChoiceSetting(
    'stats_period',
    PeriodKind.week,
    title: (texts) => texts.period,
    labels: {
      PeriodKind.week: (texts) => texts.week,
      PeriodKind.month: (texts) => texts.month,
      PeriodKind.year: (texts) => texts.year,
    },
  );

  static final taskRate = DurationSetting(
    'task_rate',
    const Duration(hours: 16),
    title: (texts) => texts.taskRate,
    help: (texts) => texts.taskRateHelp,
    max: const Duration(hours: 24),
  );

  static final defaultEstimate = DurationSetting(
    'default_estimate',
    const Duration(hours: 1),
    title: (texts) => texts.defaultEstimate,
    help: (texts) => texts.defaultEstimateHelp,
  );

  static final countDays = ChoiceSetting(
    'count_days',
    CountDays.fromToday,
    title: (texts) => texts.countDays,
    labels: {
      CountDays.fromToday: (texts) => texts.countDaysToday,
      CountDays.wholePeriod: (texts) => texts.countDaysWhole,
    },
  );

  static final countRepetitions = ChoiceSetting(
    'count_repetitions',
    RepetitionKind.all,
    title: (texts) => texts.countRepetitions,
    labels: {
      RepetitionKind.all: (texts) => texts.countRepetitionsAll,
      RepetitionKind.strict: (texts) => texts.countRepetitionsStrict,
      RepetitionKind.none: (texts) => texts.countRepetitionsNone,
    },
  );

  static final workloadTasks = ChoiceSetting(
    'workload_tasks',
    WorkloadTasks.due,
    title: (texts) => texts.workloadTasks,
    labels: {
      WorkloadTasks.due: (texts) => texts.workloadTasksDue,
      WorkloadTasks.completed: (texts) => texts.workloadTasksCompleted,
      WorkloadTasks.everything: (texts) => texts.workloadTasksEverything,
    },
  );

  static final styleKind = ChoiceSetting(
    'style_kind',
    StyleKind.catppuccin,
    title: (texts) => texts.customStyle,
    labels: {
      StyleKind.catppuccin: (_) => 'Catppuccin',
      StyleKind.colors: (texts) => texts.customColors,
      StyleKind.text: (texts) => texts.styleText,
    },
  );

  /// The text of a `CustomStyle`.
  static final customColors = TextSetting(
    'custom_colors',
    title: (texts) => texts.customColors,
    isValid: CustomStyle.isValid,
  );

  /// The text of a `CustomStyle` as the user wrote it, with comments.
  static final styleText = TextSetting(
    'style_text',
    title: (texts) => texts.styleText,
    isValid: CustomStyle.isValid,
  );

  static final darkPalette = ChoiceSetting(
    'dark_palette',
    DarkPalette.mocha,
    title: (texts) => texts.darkPalette,
    labels: {
      // Names of palettes are not translated.
      DarkPalette.mocha: (_) => 'Mocha',
      DarkPalette.macchiato: (_) => 'Macchiato',
      DarkPalette.frappe: (_) => 'Frappé',
    },
  );

  static final accent = ChoiceSetting(
    'accent',
    Accent.mauve,
    title: (texts) => texts.accent,
    labels: {
      for (final accent in Accent.values)
        accent: (_) => accent.name[0].toUpperCase() + accent.name.substring(1),
    },
  );

  static final tasksWithTime = SwitchSetting(
    'tasks_with_time',
    true,
    title: (texts) => texts.tasksWithTime,
    help: (texts) => texts.tasksWithTimeHelp,
  );

  static final morningSummary = SwitchSetting(
    'morning_summary',
    false,
    title: (texts) => texts.morningSummary,
    help: (texts) => texts.morningSummaryHelp,
  );

  static final summaryTime = TimeSetting(
    'summary_time',
    const TimeOfDay(hour: 9, minute: 0),
    title: (texts) => texts.summaryTime,
  );

  static final swipeRight = _gesture(
    'swipe_right',
    TaskGesture.complete,
    title: (texts) => texts.swipeRight,
  );

  static final swipeLeft = _gesture(
    'swipe_left',
    TaskGesture.editText,
    title: (texts) => texts.swipeLeft,
  );

  static final longTap = _gesture(
    'long_tap',
    TaskGesture.select,
    title: (texts) => texts.longTap,
    help: (texts) => texts.longTapHelp,
  );

  /// Everything that is stored. A setting that is not here is forgotten when
  /// the application is closed.
  static final List<Setting<Object?>> all = [
    taskLayout,
    addTasksWith,
    textLines,
    theme,
    textSize,
    timeFormat,
    showCat,
    tabLabels,
    sorting,
    doneTasks,
    autoArchive,
    futureTasks,
    overdueTasks,
    filterOrder,
    tagOrder,
    showTagCounts,
    syncMode,
    syncInterval,
    commitMessage,
    showFilterButton,
    rememberFilter,
    undoMessages,
    keepSelection,
    completionEffect,
    adaptToWidth,
    calendarPeriod,
    showStarts,
    showRepetitions,
    untimedTasks,
    periodSwitch,
    pullPeriod,
    statsPeriod,
    taskRate,
    defaultEstimate,
    countDays,
    countRepetitions,
    workloadTasks,
    styleKind,
    customColors,
    styleText,
    darkPalette,
    accent,
    tasksWithTime,
    morningSummary,
    summaryTime,
    swipeRight,
    swipeLeft,
    longTap,
  ];

  static ChoiceSetting<TaskGesture> _gesture(
    String key,
    TaskGesture value, {
    required Label title,
    Label? help,
  }) => ChoiceSetting(
    key,
    value,
    title: title,
    help: help,
    labels: {for (final gesture in TaskGesture.values) gesture: gesture.label},
  );
}
