// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'texts.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class TextsEn extends Texts {
  TextsEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get settings => 'Settings';

  @override
  String get tryAgain => 'Try again';

  @override
  String get add => 'Add';

  @override
  String addSeveral(int count) {
    return 'Add $count';
  }

  @override
  String get skip => 'Skip';

  @override
  String get remove => 'Remove';

  @override
  String get back => 'Back';

  @override
  String get name => 'Name';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get filterHint => 'Smart filter: (today | overdue) & @home';

  @override
  String get saveFilter => 'Save filter';

  @override
  String get clearFilter => 'Clear filter';

  @override
  String get loadingTasks => 'Loading tasks';

  @override
  String get loadingFailed => 'Could not load tasks';

  @override
  String get synchronizing => 'Synchronizing';

  @override
  String get synchronize => 'Synchronize';

  @override
  String get synchronized => 'Synchronized';

  @override
  String get taskDeleted => 'Task deleted';

  @override
  String get noMatchingTasks => 'No matching tasks';

  @override
  String get noTasks => 'No tasks';

  @override
  String get allDone => 'All done';

  @override
  String get editTask => 'Edit task';

  @override
  String get dueDate => 'Due date';

  @override
  String get noDate => 'No date';

  @override
  String get noTime => 'No time';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get priority => 'Priority';

  @override
  String get none => 'None';

  @override
  String get emptyTask => 'Write what to do';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get synchronization => 'Synchronization';

  @override
  String get syncOff =>
      'Keep tasks in your own Git repository and use them on several devices.';

  @override
  String get syncNotYet => 'Git is used. Not synchronized since the start.';

  @override
  String get turnOff => 'Turn off';

  @override
  String get setUp => 'Set up';

  @override
  String get sshKey => 'SSH private key';

  @override
  String get sshKeyFileHelp =>
      'Leave it empty to use keys from ~/.ssh/config and the SSH agent. A key with a passphrase works only with the agent.';

  @override
  String get token => 'Token for HTTPS';

  @override
  String get tokenHelp =>
      'It is kept in the secure storage of the system and is not shown again. Save an empty one to remove it.';

  @override
  String get saveToken => 'Save token';

  @override
  String get tokenSaved => 'The token is saved';

  @override
  String get tokenRemoved => 'The token is removed';

  @override
  String get sshKeySaved => 'The SSH key is saved';

  @override
  String get sshKeyHelp =>
      'Paste the text of the key. It is better to create a separate one, which has access only to the repository with tasks.';

  @override
  String get passphrase => 'Passphrase';

  @override
  String get passphraseHelp => 'Leave it empty if the key does not have one';

  @override
  String get saveKey => 'Save key';

  @override
  String get syncOn => 'Synchronization is on';

  @override
  String get turnOn => 'Turn on';

  @override
  String get syncIntro =>
      'Create an empty private repository on a server, or use the one that already has your tasks.';

  @override
  String get address => 'Address';

  @override
  String get checkAccess => 'Check access';

  @override
  String get repositoryEmpty =>
      'The repository is empty. Your tasks will be sent there.';

  @override
  String get repositoryHasFiles => 'The repository already has files.';

  @override
  String get chooseTasks => 'Tasks are different. Which ones to use?';

  @override
  String get tasksFromRepository => 'From the repository';

  @override
  String get tasksFromRepositoryHelp => 'Copies of local files are kept';

  @override
  String get tasksMerged => 'All from both';

  @override
  String get tasksMergedHelp =>
      'Tasks removed from one of the lists will return';

  @override
  String get author => 'Author of changes';

  @override
  String get email => 'Email';

  @override
  String get authorHelp => 'They are saved only in this repository';

  @override
  String get connect => 'Connect';

  @override
  String get connected => 'Connected';

  @override
  String get newServer => 'New server';

  @override
  String get serverChanged => 'The server key has changed';

  @override
  String get trust => 'Trust';

  @override
  String filterDeleted(String name) {
    return 'Filter \"$name\" is deleted';
  }

  @override
  String syncedAt(String time) {
    return 'Git is used. Synchronized at $time.';
  }

  @override
  String tasksFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks found',
      one: '1 task found',
      zero: 'No tasks found',
    );
    return '$_temp0';
  }

  @override
  String tasksDone(int done, int count) {
    return '$done of $count done';
  }

  @override
  String sectionCount(String title, int count) {
    return '$title · $count';
  }

  @override
  String doneLabel(String task) {
    return 'Done: $task';
  }

  @override
  String connectedWithCopies(String names) {
    return 'Connected. Copies of old files: $names';
  }

  @override
  String alreadyConnected(String address) {
    return 'Tasks are already in a repository connected to $address.';
  }

  @override
  String addressAndBranch(String address, String branch) {
    return '$address, branch $branch';
  }

  @override
  String tasksInFile(String file, int local, int remote) {
    return '$file: $local here, $remote in the repository';
  }

  @override
  String repositoryWillBeCreated(String directory) {
    return 'A Git repository will be created in $directory';
  }

  @override
  String compareFingerprint(String host) {
    return 'Compare this fingerprint with the one published by $host.';
  }

  @override
  String serverChangedHelp(String host) {
    return 'Another computer can pretend to be $host. Continue only if you know why the key is different.';
  }

  @override
  String get tasks => 'Tasks';

  @override
  String get on => 'On';

  @override
  String get off => 'Off';

  @override
  String get clear => 'Clear';

  @override
  String get searchSettings => 'Search settings';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String get advanced => 'Advanced';

  @override
  String advancedChanged(int count) {
    return 'Advanced · $count changed';
  }

  @override
  String get appearance => 'Appearance';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get timeFormat => 'Time Format';

  @override
  String get timeFormatTwelve => '12-hour format';

  @override
  String get timeFormatTwentyFour => '24-hour format';

  @override
  String get textSize => 'Font Size';

  @override
  String get textSizeSmall => 'Small';

  @override
  String get textSizeDefault => 'Default';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeExtraLarge => 'Extra Large';

  @override
  String get showCat => 'Show Cat';

  @override
  String get tabLabels => 'Tab Labels';

  @override
  String get tabLabelsOpen => 'Open Tab';

  @override
  String get tabLabelsAll => 'All Tabs';

  @override
  String get tabLabelsNone => 'None';

  @override
  String get about => 'About';

  @override
  String get version => 'Version';

  @override
  String get sourceCode => 'Source code';

  @override
  String get licenses => 'Licenses of libraries';

  @override
  String hours(int count) {
    return '$count h';
  }

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String get taskLayout => 'Task Layout';

  @override
  String get taskLayoutCompact => 'Compact';

  @override
  String get taskLayoutDetailed => 'Detailed';

  @override
  String get textLines => 'Text Lines';

  @override
  String get textLinesThree => 'Up to Three';

  @override
  String get textLinesOne => 'One';

  @override
  String get textLinesAll => 'All';

  @override
  String get noTasksHint =>
      'Add the first one with the + button. The cat can wait.';

  @override
  String get newTaskHint => '(A) Buy cat food +home due:tomorrow';

  @override
  String get newTask => 'New task';

  @override
  String get taskText => 'Text';

  @override
  String get startDate => 'Start date';

  @override
  String get repeat => 'Repeat';

  @override
  String get estimate => 'Estimate';

  @override
  String get estimateHelp => 'For example, 1:30, 90m or 2h';

  @override
  String get project => 'Project';

  @override
  String get context => 'Context';

  @override
  String get projects => 'Projects';

  @override
  String get contexts => 'Contexts';

  @override
  String get newTag => 'New';

  @override
  String get newProject => 'New project';

  @override
  String get newContext => 'New context';

  @override
  String get saturday => 'Saturday';

  @override
  String get nextWeek => 'Next week';

  @override
  String get time => 'Time';

  @override
  String get never => 'Never';

  @override
  String get everyDay => 'Every day';

  @override
  String get everyWeek => 'Every week';

  @override
  String get everyMonth => 'Every month';

  @override
  String get everyYear => 'Every year';

  @override
  String get fromDueDate => 'From the due date';

  @override
  String get fromDueDateHelp =>
      'The next date is counted from the due date, not from the day of completion';

  @override
  String get other => 'Other';

  @override
  String get addTasksWith => 'Add Tasks With';

  @override
  String get quickPanel => 'Quick Panel';

  @override
  String get taskForm => 'Task Form';

  @override
  String get gestures => 'Gestures';

  @override
  String get swipeRight => 'Swipe Right';

  @override
  String get swipeLeft => 'Swipe Left';

  @override
  String get longTap => 'Long Tap';

  @override
  String get longTapHelp => 'A right click always opens the menu';

  @override
  String get gestureComplete => 'Complete';

  @override
  String get gestureEditText => 'Edit Text';

  @override
  String get gestureOpenForm => 'Open Task Form';

  @override
  String get gestureOpenMenu => 'Open Menu';

  @override
  String get gestureDelete => 'Delete';

  @override
  String get gestureNothing => 'Nothing';

  @override
  String get undoMessages => 'Undo Messages';

  @override
  String get undoMessagesHelp =>
      'Without them, deleting asks for a confirmation';

  @override
  String get keepSelection => 'Keep Selection';

  @override
  String get keepSelectionHelp =>
      'Tasks stay selected after you change their date, time, priority, estimate, projects or contexts';

  @override
  String get completionEffect => 'Completion Effect';

  @override
  String get completionCalm => 'Calm';

  @override
  String get completionCelebration => 'Celebration';

  @override
  String get completionNone => 'None';

  @override
  String tasksAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks added',
      one: 'Task added',
    );
    return '$_temp0';
  }

  @override
  String get taskCompleted => 'Task completed';

  @override
  String get taskReturned => 'Task returned';

  @override
  String get taskChanged => 'Task changed';

  @override
  String get actionUndone => 'Undone';

  @override
  String get deleteTask => 'Delete this task?';

  @override
  String get exampleSwipeRight => 'Swipe right to complete me';

  @override
  String get exampleSwipeLeft => 'Swipe left to change my text';

  @override
  String get exampleTap => 'Tap me to see all fields +tasukami @phone';

  @override
  String get exampleHold =>
      'Hold me to select several tasks and change them at once';

  @override
  String get exampleClickCheckbox => 'Click the circle to complete me';

  @override
  String get exampleClick => 'Click me to see all fields +tasukami @computer';

  @override
  String get exampleRightClick =>
      'Right click me to choose a due date or priority';

  @override
  String get examplesHelp => 'These are examples. Try them.';

  @override
  String get removeExamples => 'Remove examples';

  @override
  String get examplesRemoved => 'Examples removed';

  @override
  String get connectWithGit => 'Connect with Git';

  @override
  String get allDoneToday => 'All done for today';

  @override
  String get overdue => 'Overdue';

  @override
  String get done => 'Done';

  @override
  String get noPriority => 'No priority';

  @override
  String get noProject => 'No project';

  @override
  String get noContext => 'No context';

  @override
  String priorityName(String name) {
    return 'Priority $name';
  }

  @override
  String get todayTooBusy => 'too much for today';

  @override
  String get moveToToday => 'Move to today';

  @override
  String tasksMoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks moved to today',
      one: '1 task moved to today',
    );
    return '$_temp0';
  }

  @override
  String get dayPlan => 'Day Plan';

  @override
  String get nothingToPlan => 'Nothing to plan';

  @override
  String get chooseAllOverdue => 'Choose all overdue tasks';

  @override
  String plannedTime(String load, String rate) {
    return 'Planned $load of $rate';
  }

  @override
  String timeLeft(String time) {
    return '$time left';
  }

  @override
  String timeOver(String time) {
    return '$time does not fit';
  }

  @override
  String moveTasksToToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count tasks to today',
      one: 'Move 1 task to today',
      zero: 'No tasks to move',
    );
    return '$_temp0';
  }

  @override
  String get sort => 'Sort';

  @override
  String get sortDue => 'Due Date';

  @override
  String get sortTime => 'Time';

  @override
  String get sortPriority => 'Priority';

  @override
  String get sortProject => 'Project';

  @override
  String get sortContext => 'Context';

  @override
  String get sortText => 'Task Text';

  @override
  String get sortCreated => 'Creation Date';

  @override
  String get sortStart => 'Start Date';

  @override
  String get sortFile => 'File Order';

  @override
  String get detailedLayout => 'Detailed layout';

  @override
  String get showFutureTasks => 'Show future tasks';

  @override
  String get futureTasks => 'Future Tasks';

  @override
  String get futureTasksHelp => 'Tasks whose start date has not come yet';

  @override
  String get futureHidden => 'Hidden';

  @override
  String get futurePale => 'Pale';

  @override
  String get futureNormal => 'Normal';

  @override
  String get overdueTasks => 'Overdue Tasks';

  @override
  String get overdueSectionWithButton => 'Section With Button';

  @override
  String get overdueSection => 'Section';

  @override
  String get overdueByDate => 'By Date';

  @override
  String get filters => 'Filters';

  @override
  String get allTasks => 'All tasks';

  @override
  String get savedFilters => 'Saved filters';

  @override
  String get editInSearch => 'Edit in Smart Filter';

  @override
  String get openFilters => 'Open filters';

  @override
  String get rename => 'Rename';

  @override
  String get renameTagHelp =>
      'It is changed in all tasks, except for archived ones.';

  @override
  String tagExists(String name) {
    return '\"$name\" already exists. The two will be joined.';
  }

  @override
  String get filterExists =>
      'A filter with this name already exists. It will be replaced.';

  @override
  String tagRenamed(String name) {
    return '\"$name\" is renamed';
  }

  @override
  String get invalidName => 'A name must be one word';

  @override
  String get filterOrder => 'Order of Filters';

  @override
  String get filterOrderHelp => 'To drag, hold a filter in the side menu';

  @override
  String get filterOrderDragging => 'By Dragging';

  @override
  String get tagOrder => 'Order of Projects';

  @override
  String get tagOrderHelp =>
      'Also of contexts. To drag, hold one in the side menu';

  @override
  String get tagOrderAlphabetical => 'Alphabetical';

  @override
  String get tagOrderMostTasks => 'Most Tasks First';

  @override
  String get showTagCounts => 'Show Number of Tasks';

  @override
  String get archive => 'Archive';

  @override
  String get emptyArchive => 'The archive is empty';

  @override
  String get emptyArchiveHelp =>
      'Move completed tasks here with the Archive button.';

  @override
  String get returnTask => 'Return to the list';

  @override
  String tasksArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks archived',
      one: '1 task archived',
    );
    return '$_temp0';
  }

  @override
  String get autoArchive => 'Archive Automatically';

  @override
  String get autoArchiveHelp =>
      'Before synchronization, or when the application is opened if synchronization is off';

  @override
  String get autoArchiveNever => 'Never';

  @override
  String get autoArchiveNextDay => 'The Next Day';

  @override
  String get autoArchiveWeek => 'After a Week';

  @override
  String get autoArchiveMonth => 'After 30 Days';

  @override
  String get doneTasks => 'Done Tasks';

  @override
  String get doneTasksSection => 'Done Section';

  @override
  String get doneTasksArchive => 'Archive View';

  @override
  String get showDoneTasks => 'Show done tasks';

  @override
  String get nothingNow => 'Nothing to do now';

  @override
  String get nothingNowHelp => 'Other tasks start later.';

  @override
  String get syncIsOff => 'Off. Tap to connect a repository.';

  @override
  String get syncOffline => 'No network. Changes will be sent later.';

  @override
  String syncTime(String time) {
    return 'Last time at $time';
  }

  @override
  String get syncNotYetShort => 'Not yet since the start';

  @override
  String get syncMode => 'Synchronize';

  @override
  String get syncAutomatically => 'Automatically';

  @override
  String get syncWhenOpened => 'When Opened';

  @override
  String get syncManually => 'Manually';

  @override
  String get syncInterval => 'Send Changes';

  @override
  String get syncIntervalHelp =>
      'Only if tasks are synchronized automatically. Changes are also sent when you leave the application.';

  @override
  String get syncIntervalSeconds => 'After a Few Seconds';

  @override
  String get syncIntervalFiveMinutes => 'Every 5 Minutes';

  @override
  String get syncIntervalFifteenMinutes => 'Every 15 Minutes';

  @override
  String get syncIntervalHour => 'Every Hour';

  @override
  String get commitMessage => 'Commit Message';

  @override
  String get commitMessageHelp => 'For new commits from this application';

  @override
  String get openFiltersError => 'Open filters. Synchronization has failed.';

  @override
  String get gestureSelect => 'Select';

  @override
  String get closeSelection => 'Close selection';

  @override
  String get selectAll => 'Select all';

  @override
  String tasksSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are selected',
      one: '1 task is selected',
    );
    return '$_temp0';
  }

  @override
  String get projectsAndContexts => 'Projects and contexts';

  @override
  String tasksCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks completed',
      one: '1 task completed',
    );
    return '$_temp0';
  }

  @override
  String tasksReturned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks returned',
      one: '1 task returned',
    );
    return '$_temp0';
  }

  @override
  String tasksChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks changed',
      one: '1 task changed',
    );
    return '$_temp0';
  }

  @override
  String tasksDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks deleted',
      one: '1 task deleted',
    );
    return '$_temp0';
  }

  @override
  String deleteTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count tasks?',
      one: 'Delete 1 task?',
    );
    return '$_temp0';
  }

  @override
  String get filter => 'Filter';

  @override
  String get apply => 'Apply';

  @override
  String get query => 'Query';

  @override
  String get editInQuery => 'Edit it in Query';

  @override
  String get invertFilter => 'Invert';

  @override
  String get invertFilterHelp => 'Show tasks without the selected ones';

  @override
  String get rememberFilter => 'Remember Last Filter';

  @override
  String get rememberFilterHelp =>
      'The list opens with the filter that was used last';

  @override
  String get showFilterButton => 'Show Filter Button';

  @override
  String get showFilterButtonHelp =>
      'A long tap on the sort button also opens the filter';

  @override
  String get queryDates => 'Due today or overdue. Also: tomorrow, yesterday.';

  @override
  String get queryAnd => 'Both conditions';

  @override
  String get queryNot => 'Everything except this';

  @override
  String get queryPriority => 'One priority, or a range';

  @override
  String get queryImportant => 'Priorities from A to D';

  @override
  String get queryDue =>
      'Also \"due after:\" and \"due:\", with a date like 2026-12-31';

  @override
  String get queryDays => 'Due in the next 7 days';

  @override
  String get queryPeriods =>
      'Due on any day of it, from Monday for a week. Also: this year.';

  @override
  String get queryField => 'Any value of this field, or one of them: rec:1w';

  @override
  String get queryRepetitions =>
      'Repeats every day or week. Also: monthly, yearly, and business for every business day.';

  @override
  String get queryNone =>
      'Without a date or a project. Also: no context, no time, no est, no pri.';

  @override
  String get queryWildcard => 'Names that start in this way';

  @override
  String get queryText =>
      'Words in the text. Quotes are for words with a meaning.';

  @override
  String get queryDone => 'Completed tasks, or all of them';

  @override
  String sortDefault(String order) {
    return 'Default ($order)';
  }

  @override
  String get querySort =>
      'The order, always at the end: due, priority, project, context, text, created, start, file';

  @override
  String get pin => 'Pin above the list';

  @override
  String get unpin => 'Unpin';

  @override
  String unpinned(String name) {
    return '\"$name\" is unpinned';
  }

  @override
  String tooManyPins(int count) {
    return 'Only $count filters can be pinned';
  }

  @override
  String get adaptToWidth => 'Adapt to Width';

  @override
  String get adaptToWidthHelp => 'Menus are at the side in a wide window';

  @override
  String get exampleAdd => 'Press N to add your own task';

  @override
  String get search => 'Search';

  @override
  String get calendar => 'Calendar';

  @override
  String get nothingPlanned => 'Nothing is planned';

  @override
  String get starts => 'Starts';

  @override
  String get futureRepetition => 'Future repetition';

  @override
  String get day => 'Day';

  @override
  String get week => 'Week';

  @override
  String get month => 'Month';

  @override
  String get year => 'Year';

  @override
  String get period => 'Period';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String tasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'no tasks',
    );
    return '$_temp0';
  }

  @override
  String get showStarts => 'Show Starting Tasks';

  @override
  String get showStartsHelp => 'On the day of their start date';

  @override
  String get showRepetitions => 'Show Future Repetitions';

  @override
  String get showRepetitionsHelp => 'Only strict ones: rec:+1w';

  @override
  String get untimedTasks => 'Tasks Without Time';

  @override
  String get untimedTasksLast => 'At the Bottom';

  @override
  String get untimedTasksFirst => 'At the Top';

  @override
  String get periodSwitch => 'Period Switch';

  @override
  String get periodSwitchButtons => 'Buttons';

  @override
  String get periodSwitchMenu => 'Menu';

  @override
  String get pullPeriod => 'Pull to Change Period';

  @override
  String get pullPeriodHelp => 'Down for a month, up for a week';

  @override
  String get reminders => 'Reminders';

  @override
  String get reminderDone => 'Done';

  @override
  String get reminderSnooze => 'In 1 hour';

  @override
  String get reminderOpen => 'Open';

  @override
  String summary(int today, int overdue) {
    String _temp0 = intl.Intl.pluralLogic(
      today,
      locale: localeName,
      other: '$today tasks',
      one: '1 task',
      zero: 'no tasks',
    );
    String _temp1 = intl.Intl.pluralLogic(
      overdue,
      locale: localeName,
      other: ', $overdue overdue',
      zero: '',
    );
    return 'Today: $_temp0$_temp1';
  }

  @override
  String get tasksWithTime => 'Tasks With Time';

  @override
  String get tasksWithTimeHelp => 'At the time of the task';

  @override
  String get morningSummary => 'Morning Summary';

  @override
  String get morningSummaryHelp => 'Only if there is something to do';

  @override
  String get summaryTime => 'Summary Time';

  @override
  String get notificationsUnknown => 'Notifications do not work on this device';

  @override
  String get notificationsNeedApp =>
      'On this system, reminders come only while the application is open.';

  @override
  String get notificationsDenied =>
      'Notifications are turned off in the system, so there are no reminders.';

  @override
  String get notificationsInexact =>
      'Reminders can be a few minutes late. Allow alarms to have them on time.';

  @override
  String get notificationsAllowed => 'Notifications are allowed';

  @override
  String get openSystemSettings => 'Open system settings';

  @override
  String get allowExact => 'Allow';

  @override
  String get stats => 'Stats';

  @override
  String get left => 'Left';

  @override
  String get itFits => 'It fits';

  @override
  String get tooMuch => 'Too much';

  @override
  String loadOfRate(String load, String rate) {
    return '$load of $rate';
  }

  @override
  String leftInPeriod(String time, String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'week',
      'month': 'month',
      'other': 'year',
    });
    return '$time left this $_temp0';
  }

  @override
  String get busyDays => 'Days that do not fit';

  @override
  String moreDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more days',
      one: 'and 1 more day',
    );
    return '$_temp0';
  }

  @override
  String get workload => 'Workload';

  @override
  String get completedTime => 'Time of completed tasks';

  @override
  String rateLine(String rate) {
    return 'Dashed line: $rate a day';
  }

  @override
  String get approximate =>
      'Some future repetitions are approximate: as if every task is completed on its due date.';

  @override
  String get calendarHasLess =>
      'The calendar shows only exact ones, so it can have fewer tasks.';

  @override
  String get withoutDate => 'Without a date';

  @override
  String withoutEstimate(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks without an estimate',
      one: '1 task without an estimate',
    );
    return '$_temp0, $time each';
  }

  @override
  String get noStats => 'Nothing to count yet';

  @override
  String get noStatsHelp => 'Add tasks with a due date and an estimate.';

  @override
  String get taskRate => 'Task Rate';

  @override
  String get taskRateHelp => 'Time for tasks in one day';

  @override
  String get defaultEstimate => 'Default Estimate';

  @override
  String get defaultEstimateHelp => 'For tasks without est:';

  @override
  String get countDays => 'Count Days';

  @override
  String get countDaysToday => 'From Today';

  @override
  String get countDaysWhole => 'Whole Period';

  @override
  String get countRepetitions => 'Count Repetitions';

  @override
  String get countRepetitionsAll => 'All';

  @override
  String get countRepetitionsStrict => 'Only Strict';

  @override
  String get countRepetitionsNone => 'None';

  @override
  String get workloadTasks => 'Workload Includes';

  @override
  String get workloadTasksDue => 'Due and Overdue';

  @override
  String get workloadTasksCompleted => 'Also Completed';

  @override
  String get workloadTasksEverything => 'Everything Left';

  @override
  String get customStyle => 'Custom Style';

  @override
  String get darkPalette => 'Palette of the Dark Theme';

  @override
  String get accent => 'Accent Color';

  @override
  String get customColors => 'Custom Colors';

  @override
  String get lightTheme => 'Light theme';

  @override
  String get darkTheme => 'Dark theme';

  @override
  String get backgroundColor => 'Background';

  @override
  String get textColor => 'Text';

  @override
  String get hardToRead => 'The text is hard to read on this background.';

  @override
  String get previewTask => 'Feed the cat';

  @override
  String get previewButton => 'Button';

  @override
  String get colorCode => 'Color';

  @override
  String get colorCodeHelp => 'For example, #cba6f7';

  @override
  String get hue => 'Hue';

  @override
  String get saturation => 'Saturation';

  @override
  String get brightness => 'Brightness';

  @override
  String get choose => 'Choose';

  @override
  String get reset => 'Reset';

  @override
  String get styleText => 'Style Text';

  @override
  String get styleTextHelp =>
      'One color in a line. Colors before the first section are for both themes. A color that is not here is made from the others.';

  @override
  String styleError(int line, String message) {
    return 'Line $line: $message';
  }

  @override
  String get styleSyntax => 'write it as accent = \"#cba6f7\"';

  @override
  String styleUnknownSection(String name) {
    return 'there is no section $name, use dark or light';
  }

  @override
  String styleUnknownName(String name, String names) {
    return 'there is no color $name, use $names';
  }

  @override
  String styleWrongColor(String color) {
    return '$color is not a color, use a code such as #cba6f7';
  }

  @override
  String get styleCopied => 'Style copied';

  @override
  String get copy => 'Copy';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get lastCommits => 'Last commits';

  @override
  String get disconnect => 'Disconnect repository';

  @override
  String get disconnectQuestion => 'Disconnect the repository?';

  @override
  String get disconnectHelp =>
      'This device forgets the repository. Tasks on the server do not change. The SSH key and the token stay.';

  @override
  String get alsoDeleteTasks => 'Also delete tasks from this device';

  @override
  String get alsoDeleteTasksHelp =>
      'The list, the archive and their copies. This cannot be undone.';

  @override
  String get unsentTasks =>
      'Some tasks may not have been sent. They will be lost.';

  @override
  String get deleteAllTasks => 'Delete all tasks';

  @override
  String get deleteAllTasksQuestion => 'Delete all tasks from this device?';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get allTasksDeleted => 'Tasks are deleted from this device';

  @override
  String get share => 'Share';

  @override
  String get shareSettings => 'Share Settings';

  @override
  String get settingsNotShared => 'Saved filters are only on this device';

  @override
  String get settingsAreShared => 'Saved filters are the same on all devices';

  @override
  String settingsCanBeShared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count settings are',
      one: '1 setting is',
    );
    return '$_temp0 only on this device';
  }

  @override
  String get shareSettingsQuestion => 'Share settings with your devices?';

  @override
  String shareSettingsHelp(String file) {
    return 'Settings are moved to $file next to tasks and synchronized with them. New filters, Task Rate and Default Estimate will be shared too.';
  }

  @override
  String get settingsShared => 'Settings are shared';

  @override
  String get settingsWillBeMerged =>
      'Settings shared by all devices will be merged';
}
