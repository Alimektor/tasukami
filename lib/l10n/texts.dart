import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'texts_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Texts
/// returned by `Texts.of(context)`.
///
/// Applications need to include `Texts.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/texts.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Texts.localizationsDelegates,
///   supportedLocales: Texts.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Texts.supportedLocales
/// property.
abstract class Texts {
  Texts(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Texts of(BuildContext context) {
    return Localizations.of<Texts>(context, Texts)!;
  }

  static const LocalizationsDelegate<Texts> delegate = _TextsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addSeveral.
  ///
  /// In en, this message translates to:
  /// **'Add {count}'**
  String addSeveral(int count);

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @filterHint.
  ///
  /// In en, this message translates to:
  /// **'Smart filter: (today | overdue) & @home'**
  String get filterHint;

  /// No description provided for @saveFilter.
  ///
  /// In en, this message translates to:
  /// **'Save filter'**
  String get saveFilter;

  /// No description provided for @clearFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get clearFilter;

  /// No description provided for @loadingTasks.
  ///
  /// In en, this message translates to:
  /// **'Loading tasks'**
  String get loadingTasks;

  /// No description provided for @loadingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load tasks'**
  String get loadingFailed;

  /// No description provided for @synchronizing.
  ///
  /// In en, this message translates to:
  /// **'Synchronizing'**
  String get synchronizing;

  /// No description provided for @synchronize.
  ///
  /// In en, this message translates to:
  /// **'Synchronize'**
  String get synchronize;

  /// No description provided for @synchronized.
  ///
  /// In en, this message translates to:
  /// **'Synchronized'**
  String get synchronized;

  /// No description provided for @taskDeleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get taskDeleted;

  /// No description provided for @noMatchingTasks.
  ///
  /// In en, this message translates to:
  /// **'No matching tasks'**
  String get noMatchingTasks;

  /// No description provided for @noTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks'**
  String get noTasks;

  /// No description provided for @allDone.
  ///
  /// In en, this message translates to:
  /// **'All done'**
  String get allDone;

  /// No description provided for @editTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get editTask;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// No description provided for @noDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDate;

  /// No description provided for @noTime.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get noTime;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDate;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @emptyTask.
  ///
  /// In en, this message translates to:
  /// **'Write what to do'**
  String get emptyTask;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @synchronization.
  ///
  /// In en, this message translates to:
  /// **'Synchronization'**
  String get synchronization;

  /// No description provided for @syncOff.
  ///
  /// In en, this message translates to:
  /// **'Keep tasks in your own Git repository and use them on several devices.'**
  String get syncOff;

  /// No description provided for @syncNotYet.
  ///
  /// In en, this message translates to:
  /// **'Git is used. Not synchronized since the start.'**
  String get syncNotYet;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @setUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get setUp;

  /// No description provided for @sshKey.
  ///
  /// In en, this message translates to:
  /// **'SSH private key'**
  String get sshKey;

  /// No description provided for @sshKeyFileHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty to use keys from ~/.ssh/config and the SSH agent. A key with a passphrase works only with the agent.'**
  String get sshKeyFileHelp;

  /// No description provided for @token.
  ///
  /// In en, this message translates to:
  /// **'Token for HTTPS'**
  String get token;

  /// No description provided for @tokenHelp.
  ///
  /// In en, this message translates to:
  /// **'It is kept in the secure storage of the system and is not shown again. Save an empty one to remove it.'**
  String get tokenHelp;

  /// No description provided for @saveToken.
  ///
  /// In en, this message translates to:
  /// **'Save token'**
  String get saveToken;

  /// No description provided for @tokenSaved.
  ///
  /// In en, this message translates to:
  /// **'The token is saved'**
  String get tokenSaved;

  /// No description provided for @tokenRemoved.
  ///
  /// In en, this message translates to:
  /// **'The token is removed'**
  String get tokenRemoved;

  /// No description provided for @sshKeySaved.
  ///
  /// In en, this message translates to:
  /// **'The SSH key is saved'**
  String get sshKeySaved;

  /// No description provided for @sshKeyHelp.
  ///
  /// In en, this message translates to:
  /// **'Paste the text of the key. It is better to create a separate one, which has access only to the repository with tasks.'**
  String get sshKeyHelp;

  /// No description provided for @passphrase.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get passphrase;

  /// No description provided for @passphraseHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty if the key does not have one'**
  String get passphraseHelp;

  /// No description provided for @saveKey.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get saveKey;

  /// No description provided for @syncOn.
  ///
  /// In en, this message translates to:
  /// **'Synchronization is on'**
  String get syncOn;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @syncIntro.
  ///
  /// In en, this message translates to:
  /// **'Create an empty private repository on a server, or use the one that already has your tasks.'**
  String get syncIntro;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @checkAccess.
  ///
  /// In en, this message translates to:
  /// **'Check access'**
  String get checkAccess;

  /// No description provided for @repositoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'The repository is empty. Your tasks will be sent there.'**
  String get repositoryEmpty;

  /// No description provided for @repositoryHasFiles.
  ///
  /// In en, this message translates to:
  /// **'The repository already has files.'**
  String get repositoryHasFiles;

  /// No description provided for @chooseTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks are different. Which ones to use?'**
  String get chooseTasks;

  /// No description provided for @tasksFromRepository.
  ///
  /// In en, this message translates to:
  /// **'From the repository'**
  String get tasksFromRepository;

  /// No description provided for @tasksFromRepositoryHelp.
  ///
  /// In en, this message translates to:
  /// **'Copies of local files are kept'**
  String get tasksFromRepositoryHelp;

  /// No description provided for @tasksMerged.
  ///
  /// In en, this message translates to:
  /// **'All from both'**
  String get tasksMerged;

  /// No description provided for @tasksMergedHelp.
  ///
  /// In en, this message translates to:
  /// **'Tasks removed from one of the lists will return'**
  String get tasksMergedHelp;

  /// No description provided for @author.
  ///
  /// In en, this message translates to:
  /// **'Author of changes'**
  String get author;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @authorHelp.
  ///
  /// In en, this message translates to:
  /// **'They are saved only in this repository'**
  String get authorHelp;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @newServer.
  ///
  /// In en, this message translates to:
  /// **'New server'**
  String get newServer;

  /// No description provided for @serverChanged.
  ///
  /// In en, this message translates to:
  /// **'The server key has changed'**
  String get serverChanged;

  /// No description provided for @trust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get trust;

  /// No description provided for @filterDeleted.
  ///
  /// In en, this message translates to:
  /// **'Filter \"{name}\" is deleted'**
  String filterDeleted(String name);

  /// No description provided for @syncedAt.
  ///
  /// In en, this message translates to:
  /// **'Git is used. Synchronized at {time}.'**
  String syncedAt(String time);

  /// No description provided for @tasksFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tasks found} =1{1 task found} other{{count} tasks found}}'**
  String tasksFound(int count);

  /// No description provided for @tasksDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {count} done'**
  String tasksDone(int done, int count);

  /// No description provided for @sectionCount.
  ///
  /// In en, this message translates to:
  /// **'{title} · {count}'**
  String sectionCount(String title, int count);

  /// No description provided for @doneLabel.
  ///
  /// In en, this message translates to:
  /// **'Done: {task}'**
  String doneLabel(String task);

  /// No description provided for @connectedWithCopies.
  ///
  /// In en, this message translates to:
  /// **'Connected. Copies of old files: {names}'**
  String connectedWithCopies(String names);

  /// No description provided for @alreadyConnected.
  ///
  /// In en, this message translates to:
  /// **'Tasks are already in a repository connected to {address}.'**
  String alreadyConnected(String address);

  /// No description provided for @addressAndBranch.
  ///
  /// In en, this message translates to:
  /// **'{address}, branch {branch}'**
  String addressAndBranch(String address, String branch);

  /// No description provided for @tasksInFile.
  ///
  /// In en, this message translates to:
  /// **'{file}: {local} here, {remote} in the repository'**
  String tasksInFile(String file, int local, int remote);

  /// No description provided for @repositoryWillBeCreated.
  ///
  /// In en, this message translates to:
  /// **'A Git repository will be created in {directory}'**
  String repositoryWillBeCreated(String directory);

  /// No description provided for @compareFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Compare this fingerprint with the one published by {host}.'**
  String compareFingerprint(String host);

  /// No description provided for @serverChangedHelp.
  ///
  /// In en, this message translates to:
  /// **'Another computer can pretend to be {host}. Continue only if you know why the key is different.'**
  String serverChangedHelp(String host);

  /// No description provided for @tasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get on;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @searchSettings.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get searchSettings;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get nothingFound;

  /// No description provided for @advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advanced;

  /// No description provided for @advancedChanged.
  ///
  /// In en, this message translates to:
  /// **'Advanced · {count} changed'**
  String advancedChanged(int count);

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @timeFormat.
  ///
  /// In en, this message translates to:
  /// **'Time Format'**
  String get timeFormat;

  /// No description provided for @timeFormatTwelve.
  ///
  /// In en, this message translates to:
  /// **'12-hour format'**
  String get timeFormatTwelve;

  /// No description provided for @timeFormatTwentyFour.
  ///
  /// In en, this message translates to:
  /// **'24-hour format'**
  String get timeFormatTwentyFour;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get textSize;

  /// No description provided for @textSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get textSizeSmall;

  /// No description provided for @textSizeDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get textSizeDefault;

  /// No description provided for @textSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textSizeLarge;

  /// No description provided for @textSizeExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra Large'**
  String get textSizeExtraLarge;

  /// No description provided for @showCat.
  ///
  /// In en, this message translates to:
  /// **'Show Cat'**
  String get showCat;

  /// No description provided for @tabLabels.
  ///
  /// In en, this message translates to:
  /// **'Tab Labels'**
  String get tabLabels;

  /// No description provided for @tabLabelsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Tab'**
  String get tabLabelsOpen;

  /// No description provided for @tabLabelsAll.
  ///
  /// In en, this message translates to:
  /// **'All Tabs'**
  String get tabLabelsAll;

  /// No description provided for @tabLabelsNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get tabLabelsNone;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses of libraries'**
  String get licenses;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String hours(int count);

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutes(int count);

  /// No description provided for @taskLayout.
  ///
  /// In en, this message translates to:
  /// **'Task Layout'**
  String get taskLayout;

  /// No description provided for @taskLayoutCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get taskLayoutCompact;

  /// No description provided for @taskLayoutDetailed.
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get taskLayoutDetailed;

  /// No description provided for @textLines.
  ///
  /// In en, this message translates to:
  /// **'Text Lines'**
  String get textLines;

  /// No description provided for @textLinesThree.
  ///
  /// In en, this message translates to:
  /// **'Up to Three'**
  String get textLinesThree;

  /// No description provided for @textLinesOne.
  ///
  /// In en, this message translates to:
  /// **'One'**
  String get textLinesOne;

  /// No description provided for @textLinesAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get textLinesAll;

  /// No description provided for @noTasksHint.
  ///
  /// In en, this message translates to:
  /// **'Add the first one with the + button. The cat can wait.'**
  String get noTasksHint;

  /// No description provided for @newTaskHint.
  ///
  /// In en, this message translates to:
  /// **'(A) Buy cat food +home due:tomorrow'**
  String get newTaskHint;

  /// No description provided for @newTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get newTask;

  /// No description provided for @taskText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get taskText;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @estimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get estimate;

  /// No description provided for @estimateHelp.
  ///
  /// In en, this message translates to:
  /// **'For example, 1:30, 90m or 2h'**
  String get estimateHelp;

  /// No description provided for @project.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get project;

  /// No description provided for @context.
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get context;

  /// No description provided for @projects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projects;

  /// No description provided for @contexts.
  ///
  /// In en, this message translates to:
  /// **'Contexts'**
  String get contexts;

  /// No description provided for @newTag.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newTag;

  /// No description provided for @newProject.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get newProject;

  /// No description provided for @newContext.
  ///
  /// In en, this message translates to:
  /// **'New context'**
  String get newContext;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// No description provided for @nextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get nextWeek;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @everyWeek.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get everyWeek;

  /// No description provided for @everyMonth.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get everyMonth;

  /// No description provided for @everyYear.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get everyYear;

  /// No description provided for @fromDueDate.
  ///
  /// In en, this message translates to:
  /// **'From the due date'**
  String get fromDueDate;

  /// No description provided for @fromDueDateHelp.
  ///
  /// In en, this message translates to:
  /// **'The next date is counted from the due date, not from the day of completion'**
  String get fromDueDateHelp;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @addTasksWith.
  ///
  /// In en, this message translates to:
  /// **'Add Tasks With'**
  String get addTasksWith;

  /// No description provided for @quickPanel.
  ///
  /// In en, this message translates to:
  /// **'Quick Panel'**
  String get quickPanel;

  /// No description provided for @taskForm.
  ///
  /// In en, this message translates to:
  /// **'Task Form'**
  String get taskForm;

  /// No description provided for @gestures.
  ///
  /// In en, this message translates to:
  /// **'Gestures'**
  String get gestures;

  /// No description provided for @swipeRight.
  ///
  /// In en, this message translates to:
  /// **'Swipe Right'**
  String get swipeRight;

  /// No description provided for @swipeLeft.
  ///
  /// In en, this message translates to:
  /// **'Swipe Left'**
  String get swipeLeft;

  /// No description provided for @longTap.
  ///
  /// In en, this message translates to:
  /// **'Long Tap'**
  String get longTap;

  /// No description provided for @longTapHelp.
  ///
  /// In en, this message translates to:
  /// **'A right click always opens the menu'**
  String get longTapHelp;

  /// No description provided for @gestureComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get gestureComplete;

  /// No description provided for @gestureEditText.
  ///
  /// In en, this message translates to:
  /// **'Edit Text'**
  String get gestureEditText;

  /// No description provided for @gestureOpenForm.
  ///
  /// In en, this message translates to:
  /// **'Open Task Form'**
  String get gestureOpenForm;

  /// No description provided for @gestureOpenMenu.
  ///
  /// In en, this message translates to:
  /// **'Open Menu'**
  String get gestureOpenMenu;

  /// No description provided for @gestureDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get gestureDelete;

  /// No description provided for @gestureNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get gestureNothing;

  /// No description provided for @undoMessages.
  ///
  /// In en, this message translates to:
  /// **'Undo Messages'**
  String get undoMessages;

  /// No description provided for @undoMessagesHelp.
  ///
  /// In en, this message translates to:
  /// **'Without them, deleting asks for a confirmation'**
  String get undoMessagesHelp;

  /// No description provided for @keepSelection.
  ///
  /// In en, this message translates to:
  /// **'Keep Selection'**
  String get keepSelection;

  /// No description provided for @keepSelectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Tasks stay selected after you change their date, time, priority, estimate, projects or contexts'**
  String get keepSelectionHelp;

  /// No description provided for @completionEffect.
  ///
  /// In en, this message translates to:
  /// **'Completion Effect'**
  String get completionEffect;

  /// No description provided for @completionCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get completionCalm;

  /// No description provided for @completionCelebration.
  ///
  /// In en, this message translates to:
  /// **'Celebration'**
  String get completionCelebration;

  /// No description provided for @completionNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get completionNone;

  /// No description provided for @tasksAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Task added} other{{count} tasks added}}'**
  String tasksAdded(int count);

  /// No description provided for @taskCompleted.
  ///
  /// In en, this message translates to:
  /// **'Task completed'**
  String get taskCompleted;

  /// No description provided for @taskReturned.
  ///
  /// In en, this message translates to:
  /// **'Task returned'**
  String get taskReturned;

  /// No description provided for @taskChanged.
  ///
  /// In en, this message translates to:
  /// **'Task changed'**
  String get taskChanged;

  /// No description provided for @actionUndone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get actionUndone;

  /// No description provided for @deleteTask.
  ///
  /// In en, this message translates to:
  /// **'Delete this task?'**
  String get deleteTask;

  /// No description provided for @exampleSwipeRight.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to complete me'**
  String get exampleSwipeRight;

  /// No description provided for @exampleSwipeLeft.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to change my text'**
  String get exampleSwipeLeft;

  /// No description provided for @exampleTap.
  ///
  /// In en, this message translates to:
  /// **'Tap me to see all fields +tasukami @phone'**
  String get exampleTap;

  /// No description provided for @exampleHold.
  ///
  /// In en, this message translates to:
  /// **'Hold me to select several tasks and change them at once'**
  String get exampleHold;

  /// No description provided for @exampleClickCheckbox.
  ///
  /// In en, this message translates to:
  /// **'Click the circle to complete me'**
  String get exampleClickCheckbox;

  /// No description provided for @exampleClick.
  ///
  /// In en, this message translates to:
  /// **'Click me to see all fields +tasukami @computer'**
  String get exampleClick;

  /// No description provided for @exampleRightClick.
  ///
  /// In en, this message translates to:
  /// **'Right click me to choose a due date or priority'**
  String get exampleRightClick;

  /// No description provided for @examplesHelp.
  ///
  /// In en, this message translates to:
  /// **'These are examples. Try them.'**
  String get examplesHelp;

  /// No description provided for @removeExamples.
  ///
  /// In en, this message translates to:
  /// **'Remove examples'**
  String get removeExamples;

  /// No description provided for @examplesRemoved.
  ///
  /// In en, this message translates to:
  /// **'Examples removed'**
  String get examplesRemoved;

  /// No description provided for @connectWithGit.
  ///
  /// In en, this message translates to:
  /// **'Connect with Git'**
  String get connectWithGit;

  /// No description provided for @allDoneToday.
  ///
  /// In en, this message translates to:
  /// **'All done for today'**
  String get allDoneToday;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @noPriority.
  ///
  /// In en, this message translates to:
  /// **'No priority'**
  String get noPriority;

  /// No description provided for @noProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get noProject;

  /// No description provided for @noContext.
  ///
  /// In en, this message translates to:
  /// **'No context'**
  String get noContext;

  /// No description provided for @priorityName.
  ///
  /// In en, this message translates to:
  /// **'Priority {name}'**
  String priorityName(String name);

  /// No description provided for @todayTooBusy.
  ///
  /// In en, this message translates to:
  /// **'too much for today'**
  String get todayTooBusy;

  /// No description provided for @moveToToday.
  ///
  /// In en, this message translates to:
  /// **'Move to today'**
  String get moveToToday;

  /// No description provided for @tasksMoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task moved to today} other{{count} tasks moved to today}}'**
  String tasksMoved(int count);

  /// No description provided for @dayPlan.
  ///
  /// In en, this message translates to:
  /// **'Day Plan'**
  String get dayPlan;

  /// No description provided for @nothingToPlan.
  ///
  /// In en, this message translates to:
  /// **'Nothing to plan'**
  String get nothingToPlan;

  /// No description provided for @chooseAllOverdue.
  ///
  /// In en, this message translates to:
  /// **'Choose all overdue tasks'**
  String get chooseAllOverdue;

  /// No description provided for @plannedTime.
  ///
  /// In en, this message translates to:
  /// **'Planned {load} of {rate}'**
  String plannedTime(String load, String rate);

  /// No description provided for @timeLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String timeLeft(String time);

  /// No description provided for @timeOver.
  ///
  /// In en, this message translates to:
  /// **'{time} does not fit'**
  String timeOver(String time);

  /// No description provided for @moveTasksToToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tasks to move} =1{Move 1 task to today} other{Move {count} tasks to today}}'**
  String moveTasksToToday(int count);

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @sortDue.
  ///
  /// In en, this message translates to:
  /// **'Due Date'**
  String get sortDue;

  /// No description provided for @sortTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get sortTime;

  /// No description provided for @sortPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get sortPriority;

  /// No description provided for @sortProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get sortProject;

  /// No description provided for @sortContext.
  ///
  /// In en, this message translates to:
  /// **'Context'**
  String get sortContext;

  /// No description provided for @sortText.
  ///
  /// In en, this message translates to:
  /// **'Task Text'**
  String get sortText;

  /// No description provided for @sortCreated.
  ///
  /// In en, this message translates to:
  /// **'Creation Date'**
  String get sortCreated;

  /// No description provided for @sortStart.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get sortStart;

  /// No description provided for @sortFile.
  ///
  /// In en, this message translates to:
  /// **'File Order'**
  String get sortFile;

  /// No description provided for @detailedLayout.
  ///
  /// In en, this message translates to:
  /// **'Detailed layout'**
  String get detailedLayout;

  /// No description provided for @showFutureTasks.
  ///
  /// In en, this message translates to:
  /// **'Show future tasks'**
  String get showFutureTasks;

  /// No description provided for @futureTasks.
  ///
  /// In en, this message translates to:
  /// **'Future Tasks'**
  String get futureTasks;

  /// No description provided for @futureTasksHelp.
  ///
  /// In en, this message translates to:
  /// **'Tasks whose start date has not come yet'**
  String get futureTasksHelp;

  /// No description provided for @futureHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get futureHidden;

  /// No description provided for @futurePale.
  ///
  /// In en, this message translates to:
  /// **'Pale'**
  String get futurePale;

  /// No description provided for @futureNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get futureNormal;

  /// No description provided for @overdueTasks.
  ///
  /// In en, this message translates to:
  /// **'Overdue Tasks'**
  String get overdueTasks;

  /// No description provided for @overdueSectionWithButton.
  ///
  /// In en, this message translates to:
  /// **'Section With Button'**
  String get overdueSectionWithButton;

  /// No description provided for @overdueSection.
  ///
  /// In en, this message translates to:
  /// **'Section'**
  String get overdueSection;

  /// No description provided for @overdueByDate.
  ///
  /// In en, this message translates to:
  /// **'By Date'**
  String get overdueByDate;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @allTasks.
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get allTasks;

  /// No description provided for @savedFilters.
  ///
  /// In en, this message translates to:
  /// **'Saved filters'**
  String get savedFilters;

  /// No description provided for @editInSearch.
  ///
  /// In en, this message translates to:
  /// **'Edit in Smart Filter'**
  String get editInSearch;

  /// No description provided for @openFilters.
  ///
  /// In en, this message translates to:
  /// **'Open filters'**
  String get openFilters;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @renameTagHelp.
  ///
  /// In en, this message translates to:
  /// **'It is changed in all tasks, except for archived ones.'**
  String get renameTagHelp;

  /// No description provided for @tagExists.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" already exists. The two will be joined.'**
  String tagExists(String name);

  /// No description provided for @filterExists.
  ///
  /// In en, this message translates to:
  /// **'A filter with this name already exists. It will be replaced.'**
  String get filterExists;

  /// No description provided for @tagRenamed.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is renamed'**
  String tagRenamed(String name);

  /// No description provided for @invalidName.
  ///
  /// In en, this message translates to:
  /// **'A name must be one word'**
  String get invalidName;

  /// No description provided for @filterOrder.
  ///
  /// In en, this message translates to:
  /// **'Order of Filters'**
  String get filterOrder;

  /// No description provided for @filterOrderHelp.
  ///
  /// In en, this message translates to:
  /// **'To drag, hold a filter in the side menu'**
  String get filterOrderHelp;

  /// No description provided for @filterOrderDragging.
  ///
  /// In en, this message translates to:
  /// **'By Dragging'**
  String get filterOrderDragging;

  /// No description provided for @tagOrder.
  ///
  /// In en, this message translates to:
  /// **'Order of Projects'**
  String get tagOrder;

  /// No description provided for @tagOrderHelp.
  ///
  /// In en, this message translates to:
  /// **'Also of contexts. To drag, hold one in the side menu'**
  String get tagOrderHelp;

  /// No description provided for @tagOrderAlphabetical.
  ///
  /// In en, this message translates to:
  /// **'Alphabetical'**
  String get tagOrderAlphabetical;

  /// No description provided for @tagOrderMostTasks.
  ///
  /// In en, this message translates to:
  /// **'Most Tasks First'**
  String get tagOrderMostTasks;

  /// No description provided for @showTagCounts.
  ///
  /// In en, this message translates to:
  /// **'Show Number of Tasks'**
  String get showTagCounts;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @emptyArchive.
  ///
  /// In en, this message translates to:
  /// **'The archive is empty'**
  String get emptyArchive;

  /// No description provided for @emptyArchiveHelp.
  ///
  /// In en, this message translates to:
  /// **'Move completed tasks here with the Archive button.'**
  String get emptyArchiveHelp;

  /// No description provided for @returnTask.
  ///
  /// In en, this message translates to:
  /// **'Return to the list'**
  String get returnTask;

  /// No description provided for @tasksArchived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task archived} other{{count} tasks archived}}'**
  String tasksArchived(int count);

  /// No description provided for @autoArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive Automatically'**
  String get autoArchive;

  /// No description provided for @autoArchiveHelp.
  ///
  /// In en, this message translates to:
  /// **'Before synchronization, or when the application is opened if synchronization is off'**
  String get autoArchiveHelp;

  /// No description provided for @autoArchiveNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get autoArchiveNever;

  /// No description provided for @autoArchiveNextDay.
  ///
  /// In en, this message translates to:
  /// **'The Next Day'**
  String get autoArchiveNextDay;

  /// No description provided for @autoArchiveWeek.
  ///
  /// In en, this message translates to:
  /// **'After a Week'**
  String get autoArchiveWeek;

  /// No description provided for @autoArchiveMonth.
  ///
  /// In en, this message translates to:
  /// **'After 30 Days'**
  String get autoArchiveMonth;

  /// No description provided for @doneTasks.
  ///
  /// In en, this message translates to:
  /// **'Done Tasks'**
  String get doneTasks;

  /// No description provided for @doneTasksSection.
  ///
  /// In en, this message translates to:
  /// **'Done Section'**
  String get doneTasksSection;

  /// No description provided for @doneTasksArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive View'**
  String get doneTasksArchive;

  /// No description provided for @showDoneTasks.
  ///
  /// In en, this message translates to:
  /// **'Show done tasks'**
  String get showDoneTasks;

  /// No description provided for @nothingNow.
  ///
  /// In en, this message translates to:
  /// **'Nothing to do now'**
  String get nothingNow;

  /// No description provided for @nothingNowHelp.
  ///
  /// In en, this message translates to:
  /// **'Other tasks start later.'**
  String get nothingNowHelp;

  /// No description provided for @syncIsOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Tap to connect a repository.'**
  String get syncIsOff;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'No network. Changes will be sent later.'**
  String get syncOffline;

  /// No description provided for @syncTime.
  ///
  /// In en, this message translates to:
  /// **'Last time at {time}'**
  String syncTime(String time);

  /// No description provided for @syncNotYetShort.
  ///
  /// In en, this message translates to:
  /// **'Not yet since the start'**
  String get syncNotYetShort;

  /// No description provided for @syncMode.
  ///
  /// In en, this message translates to:
  /// **'Synchronize'**
  String get syncMode;

  /// No description provided for @syncAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Automatically'**
  String get syncAutomatically;

  /// No description provided for @syncWhenOpened.
  ///
  /// In en, this message translates to:
  /// **'When Opened'**
  String get syncWhenOpened;

  /// No description provided for @syncManually.
  ///
  /// In en, this message translates to:
  /// **'Manually'**
  String get syncManually;

  /// No description provided for @syncInterval.
  ///
  /// In en, this message translates to:
  /// **'Send Changes'**
  String get syncInterval;

  /// No description provided for @syncIntervalHelp.
  ///
  /// In en, this message translates to:
  /// **'Only if tasks are synchronized automatically. Changes are also sent when you leave the application.'**
  String get syncIntervalHelp;

  /// No description provided for @syncIntervalSeconds.
  ///
  /// In en, this message translates to:
  /// **'After a Few Seconds'**
  String get syncIntervalSeconds;

  /// No description provided for @syncIntervalFiveMinutes.
  ///
  /// In en, this message translates to:
  /// **'Every 5 Minutes'**
  String get syncIntervalFiveMinutes;

  /// No description provided for @syncIntervalFifteenMinutes.
  ///
  /// In en, this message translates to:
  /// **'Every 15 Minutes'**
  String get syncIntervalFifteenMinutes;

  /// No description provided for @syncIntervalHour.
  ///
  /// In en, this message translates to:
  /// **'Every Hour'**
  String get syncIntervalHour;

  /// No description provided for @commitMessage.
  ///
  /// In en, this message translates to:
  /// **'Commit Message'**
  String get commitMessage;

  /// No description provided for @commitMessageHelp.
  ///
  /// In en, this message translates to:
  /// **'For new commits from this application'**
  String get commitMessageHelp;

  /// No description provided for @openFiltersError.
  ///
  /// In en, this message translates to:
  /// **'Open filters. Synchronization has failed.'**
  String get openFiltersError;

  /// No description provided for @gestureSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get gestureSelect;

  /// No description provided for @closeSelection.
  ///
  /// In en, this message translates to:
  /// **'Close selection'**
  String get closeSelection;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @tasksSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task is selected} other{{count} tasks are selected}}'**
  String tasksSelected(int count);

  /// No description provided for @projectsAndContexts.
  ///
  /// In en, this message translates to:
  /// **'Projects and contexts'**
  String get projectsAndContexts;

  /// No description provided for @tasksCompleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task completed} other{{count} tasks completed}}'**
  String tasksCompleted(int count);

  /// No description provided for @tasksReturned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task returned} other{{count} tasks returned}}'**
  String tasksReturned(int count);

  /// No description provided for @tasksChanged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task changed} other{{count} tasks changed}}'**
  String tasksChanged(int count);

  /// No description provided for @tasksDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task deleted} other{{count} tasks deleted}}'**
  String tasksDeleted(int count);

  /// No description provided for @deleteTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 task?} other{Delete {count} tasks?}}'**
  String deleteTasks(int count);

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @query.
  ///
  /// In en, this message translates to:
  /// **'Query'**
  String get query;

  /// No description provided for @editInQuery.
  ///
  /// In en, this message translates to:
  /// **'Edit it in Query'**
  String get editInQuery;

  /// No description provided for @invertFilter.
  ///
  /// In en, this message translates to:
  /// **'Invert'**
  String get invertFilter;

  /// No description provided for @invertFilterHelp.
  ///
  /// In en, this message translates to:
  /// **'Show tasks without the selected ones'**
  String get invertFilterHelp;

  /// No description provided for @rememberFilter.
  ///
  /// In en, this message translates to:
  /// **'Remember Last Filter'**
  String get rememberFilter;

  /// No description provided for @rememberFilterHelp.
  ///
  /// In en, this message translates to:
  /// **'The list opens with the filter that was used last'**
  String get rememberFilterHelp;

  /// No description provided for @showFilterButton.
  ///
  /// In en, this message translates to:
  /// **'Show Filter Button'**
  String get showFilterButton;

  /// No description provided for @showFilterButtonHelp.
  ///
  /// In en, this message translates to:
  /// **'A long tap on the sort button also opens the filter'**
  String get showFilterButtonHelp;

  /// No description provided for @queryDates.
  ///
  /// In en, this message translates to:
  /// **'Due today or overdue. Also: tomorrow, yesterday.'**
  String get queryDates;

  /// No description provided for @queryAnd.
  ///
  /// In en, this message translates to:
  /// **'Both conditions'**
  String get queryAnd;

  /// No description provided for @queryNot.
  ///
  /// In en, this message translates to:
  /// **'Everything except this'**
  String get queryNot;

  /// No description provided for @queryPriority.
  ///
  /// In en, this message translates to:
  /// **'One priority, or a range'**
  String get queryPriority;

  /// No description provided for @queryImportant.
  ///
  /// In en, this message translates to:
  /// **'Priorities from A to D'**
  String get queryImportant;

  /// No description provided for @queryDue.
  ///
  /// In en, this message translates to:
  /// **'Also \"due after:\" and \"due:\", with a date like 2026-12-31'**
  String get queryDue;

  /// No description provided for @queryDays.
  ///
  /// In en, this message translates to:
  /// **'Due in the next 7 days'**
  String get queryDays;

  /// No description provided for @queryPeriods.
  ///
  /// In en, this message translates to:
  /// **'Due on any day of it, from Monday for a week. Also: this year.'**
  String get queryPeriods;

  /// No description provided for @queryField.
  ///
  /// In en, this message translates to:
  /// **'Any value of this field, or one of them: rec:1w'**
  String get queryField;

  /// No description provided for @queryRepetitions.
  ///
  /// In en, this message translates to:
  /// **'Repeats every day or week. Also: monthly, yearly, and business for every business day.'**
  String get queryRepetitions;

  /// No description provided for @queryNone.
  ///
  /// In en, this message translates to:
  /// **'Without a date or a project. Also: no context, no time, no est, no pri.'**
  String get queryNone;

  /// No description provided for @queryWildcard.
  ///
  /// In en, this message translates to:
  /// **'Names that start in this way'**
  String get queryWildcard;

  /// No description provided for @queryText.
  ///
  /// In en, this message translates to:
  /// **'Words in the text. Quotes are for words with a meaning.'**
  String get queryText;

  /// No description provided for @queryDone.
  ///
  /// In en, this message translates to:
  /// **'Completed tasks, or all of them'**
  String get queryDone;

  /// No description provided for @sortDefault.
  ///
  /// In en, this message translates to:
  /// **'Default ({order})'**
  String sortDefault(String order);

  /// No description provided for @querySort.
  ///
  /// In en, this message translates to:
  /// **'The order, always at the end: due, priority, project, context, text, created, start, file'**
  String get querySort;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'Pin above the list'**
  String get pin;

  /// No description provided for @unpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpin;

  /// No description provided for @unpinned.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is unpinned'**
  String unpinned(String name);

  /// No description provided for @tooManyPins.
  ///
  /// In en, this message translates to:
  /// **'Only {count} filters can be pinned'**
  String tooManyPins(int count);

  /// No description provided for @adaptToWidth.
  ///
  /// In en, this message translates to:
  /// **'Adapt to Width'**
  String get adaptToWidth;

  /// No description provided for @adaptToWidthHelp.
  ///
  /// In en, this message translates to:
  /// **'Menus are at the side in a wide window'**
  String get adaptToWidthHelp;

  /// No description provided for @exampleAdd.
  ///
  /// In en, this message translates to:
  /// **'Press N to add your own task'**
  String get exampleAdd;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @nothingPlanned.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned'**
  String get nothingPlanned;

  /// No description provided for @starts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get starts;

  /// No description provided for @futureRepetition.
  ///
  /// In en, this message translates to:
  /// **'Future repetition'**
  String get futureRepetition;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get week;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @tasksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no tasks} =1{1 task} other{{count} tasks}}'**
  String tasksCount(int count);

  /// No description provided for @showStarts.
  ///
  /// In en, this message translates to:
  /// **'Show Starting Tasks'**
  String get showStarts;

  /// No description provided for @showStartsHelp.
  ///
  /// In en, this message translates to:
  /// **'On the day of their start date'**
  String get showStartsHelp;

  /// No description provided for @showRepetitions.
  ///
  /// In en, this message translates to:
  /// **'Show Future Repetitions'**
  String get showRepetitions;

  /// No description provided for @showRepetitionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Only strict ones: rec:+1w'**
  String get showRepetitionsHelp;

  /// No description provided for @untimedTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks Without Time'**
  String get untimedTasks;

  /// No description provided for @untimedTasksLast.
  ///
  /// In en, this message translates to:
  /// **'At the Bottom'**
  String get untimedTasksLast;

  /// No description provided for @untimedTasksFirst.
  ///
  /// In en, this message translates to:
  /// **'At the Top'**
  String get untimedTasksFirst;

  /// No description provided for @periodSwitch.
  ///
  /// In en, this message translates to:
  /// **'Period Switch'**
  String get periodSwitch;

  /// No description provided for @periodSwitchButtons.
  ///
  /// In en, this message translates to:
  /// **'Buttons'**
  String get periodSwitchButtons;

  /// No description provided for @periodSwitchMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get periodSwitchMenu;

  /// No description provided for @pullPeriod.
  ///
  /// In en, this message translates to:
  /// **'Pull to Change Period'**
  String get pullPeriod;

  /// No description provided for @pullPeriodHelp.
  ///
  /// In en, this message translates to:
  /// **'Down for a month, up for a week'**
  String get pullPeriodHelp;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @reminderDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get reminderDone;

  /// No description provided for @reminderSnooze.
  ///
  /// In en, this message translates to:
  /// **'In 1 hour'**
  String get reminderSnooze;

  /// No description provided for @reminderOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get reminderOpen;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Today: {today, plural, =0{no tasks} =1{1 task} other{{today} tasks}}{overdue, plural, =0{} other{, {overdue} overdue}}'**
  String summary(int today, int overdue);

  /// No description provided for @tasksWithTime.
  ///
  /// In en, this message translates to:
  /// **'Tasks With Time'**
  String get tasksWithTime;

  /// No description provided for @tasksWithTimeHelp.
  ///
  /// In en, this message translates to:
  /// **'At the time of the task'**
  String get tasksWithTimeHelp;

  /// No description provided for @morningSummary.
  ///
  /// In en, this message translates to:
  /// **'Morning Summary'**
  String get morningSummary;

  /// No description provided for @morningSummaryHelp.
  ///
  /// In en, this message translates to:
  /// **'Only if there is something to do'**
  String get morningSummaryHelp;

  /// No description provided for @summaryTime.
  ///
  /// In en, this message translates to:
  /// **'Summary Time'**
  String get summaryTime;

  /// No description provided for @notificationsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Notifications do not work on this device'**
  String get notificationsUnknown;

  /// No description provided for @notificationsNeedApp.
  ///
  /// In en, this message translates to:
  /// **'On this system, reminders come only while the application is open.'**
  String get notificationsNeedApp;

  /// No description provided for @notificationsDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off in the system, so there are no reminders.'**
  String get notificationsDenied;

  /// No description provided for @notificationsInexact.
  ///
  /// In en, this message translates to:
  /// **'Reminders can be a few minutes late. Allow alarms to have them on time.'**
  String get notificationsInexact;

  /// No description provided for @notificationsAllowed.
  ///
  /// In en, this message translates to:
  /// **'Notifications are allowed'**
  String get notificationsAllowed;

  /// No description provided for @openSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get openSystemSettings;

  /// No description provided for @allowExact.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allowExact;

  /// No description provided for @stats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get stats;

  /// No description provided for @left.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get left;

  /// No description provided for @itFits.
  ///
  /// In en, this message translates to:
  /// **'It fits'**
  String get itFits;

  /// No description provided for @tooMuch.
  ///
  /// In en, this message translates to:
  /// **'Too much'**
  String get tooMuch;

  /// No description provided for @loadOfRate.
  ///
  /// In en, this message translates to:
  /// **'{load} of {rate}'**
  String loadOfRate(String load, String rate);

  /// No description provided for @leftInPeriod.
  ///
  /// In en, this message translates to:
  /// **'{time} left this {period, select, week{week} month{month} other{year}}'**
  String leftInPeriod(String time, String period);

  /// No description provided for @busyDays.
  ///
  /// In en, this message translates to:
  /// **'Days that do not fit'**
  String get busyDays;

  /// No description provided for @moreDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{and 1 more day} other{and {count} more days}}'**
  String moreDays(int count);

  /// No description provided for @workload.
  ///
  /// In en, this message translates to:
  /// **'Workload'**
  String get workload;

  /// No description provided for @completedTime.
  ///
  /// In en, this message translates to:
  /// **'Time of completed tasks'**
  String get completedTime;

  /// No description provided for @rateLine.
  ///
  /// In en, this message translates to:
  /// **'Dashed line: {rate} a day'**
  String rateLine(String rate);

  /// No description provided for @approximate.
  ///
  /// In en, this message translates to:
  /// **'Some future repetitions are approximate: as if every task is completed on its due date.'**
  String get approximate;

  /// No description provided for @calendarHasLess.
  ///
  /// In en, this message translates to:
  /// **'The calendar shows only exact ones, so it can have fewer tasks.'**
  String get calendarHasLess;

  /// No description provided for @withoutDate.
  ///
  /// In en, this message translates to:
  /// **'Without a date'**
  String get withoutDate;

  /// No description provided for @withoutEstimate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task without an estimate} other{{count} tasks without an estimate}}, {time} each'**
  String withoutEstimate(int count, String time);

  /// No description provided for @noStats.
  ///
  /// In en, this message translates to:
  /// **'Nothing to count yet'**
  String get noStats;

  /// No description provided for @noStatsHelp.
  ///
  /// In en, this message translates to:
  /// **'Add tasks with a due date and an estimate.'**
  String get noStatsHelp;

  /// No description provided for @taskRate.
  ///
  /// In en, this message translates to:
  /// **'Task Rate'**
  String get taskRate;

  /// No description provided for @taskRateHelp.
  ///
  /// In en, this message translates to:
  /// **'Time for tasks in one day'**
  String get taskRateHelp;

  /// No description provided for @defaultEstimate.
  ///
  /// In en, this message translates to:
  /// **'Default Estimate'**
  String get defaultEstimate;

  /// No description provided for @defaultEstimateHelp.
  ///
  /// In en, this message translates to:
  /// **'For tasks without est:'**
  String get defaultEstimateHelp;

  /// No description provided for @countDays.
  ///
  /// In en, this message translates to:
  /// **'Count Days'**
  String get countDays;

  /// No description provided for @countDaysToday.
  ///
  /// In en, this message translates to:
  /// **'From Today'**
  String get countDaysToday;

  /// No description provided for @countDaysWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole Period'**
  String get countDaysWhole;

  /// No description provided for @countRepetitions.
  ///
  /// In en, this message translates to:
  /// **'Count Repetitions'**
  String get countRepetitions;

  /// No description provided for @countRepetitionsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get countRepetitionsAll;

  /// No description provided for @countRepetitionsStrict.
  ///
  /// In en, this message translates to:
  /// **'Only Strict'**
  String get countRepetitionsStrict;

  /// No description provided for @countRepetitionsNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get countRepetitionsNone;

  /// No description provided for @workloadTasks.
  ///
  /// In en, this message translates to:
  /// **'Workload Includes'**
  String get workloadTasks;

  /// No description provided for @workloadTasksDue.
  ///
  /// In en, this message translates to:
  /// **'Due and Overdue'**
  String get workloadTasksDue;

  /// No description provided for @workloadTasksCompleted.
  ///
  /// In en, this message translates to:
  /// **'Also Completed'**
  String get workloadTasksCompleted;

  /// No description provided for @workloadTasksEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything Left'**
  String get workloadTasksEverything;

  /// No description provided for @customStyle.
  ///
  /// In en, this message translates to:
  /// **'Custom Style'**
  String get customStyle;

  /// No description provided for @darkPalette.
  ///
  /// In en, this message translates to:
  /// **'Palette of the Dark Theme'**
  String get darkPalette;

  /// No description provided for @accent.
  ///
  /// In en, this message translates to:
  /// **'Accent Color'**
  String get accent;

  /// No description provided for @customColors.
  ///
  /// In en, this message translates to:
  /// **'Custom Colors'**
  String get customColors;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light theme'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get darkTheme;

  /// No description provided for @backgroundColor.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get backgroundColor;

  /// No description provided for @textColor.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get textColor;

  /// No description provided for @hardToRead.
  ///
  /// In en, this message translates to:
  /// **'The text is hard to read on this background.'**
  String get hardToRead;

  /// No description provided for @previewTask.
  ///
  /// In en, this message translates to:
  /// **'Feed the cat'**
  String get previewTask;

  /// No description provided for @previewButton.
  ///
  /// In en, this message translates to:
  /// **'Button'**
  String get previewButton;

  /// No description provided for @colorCode.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get colorCode;

  /// No description provided for @colorCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'For example, #cba6f7'**
  String get colorCodeHelp;

  /// No description provided for @hue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get hue;

  /// No description provided for @saturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturation;

  /// No description provided for @brightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get brightness;

  /// No description provided for @choose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get choose;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @styleText.
  ///
  /// In en, this message translates to:
  /// **'Style Text'**
  String get styleText;

  /// No description provided for @styleTextHelp.
  ///
  /// In en, this message translates to:
  /// **'One color in a line. Colors before the first section are for both themes. A color that is not here is made from the others.'**
  String get styleTextHelp;

  /// No description provided for @styleError.
  ///
  /// In en, this message translates to:
  /// **'Line {line}: {message}'**
  String styleError(int line, String message);

  /// No description provided for @styleSyntax.
  ///
  /// In en, this message translates to:
  /// **'write it as accent = \"#cba6f7\"'**
  String get styleSyntax;

  /// No description provided for @styleUnknownSection.
  ///
  /// In en, this message translates to:
  /// **'there is no section {name}, use dark or light'**
  String styleUnknownSection(String name);

  /// No description provided for @styleUnknownName.
  ///
  /// In en, this message translates to:
  /// **'there is no color {name}, use {names}'**
  String styleUnknownName(String name, String names);

  /// No description provided for @styleWrongColor.
  ///
  /// In en, this message translates to:
  /// **'{color} is not a color, use a code such as #cba6f7'**
  String styleWrongColor(String color);

  /// No description provided for @styleCopied.
  ///
  /// In en, this message translates to:
  /// **'Style copied'**
  String get styleCopied;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @lastCommits.
  ///
  /// In en, this message translates to:
  /// **'Last commits'**
  String get lastCommits;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect repository'**
  String get disconnect;

  /// No description provided for @disconnectQuestion.
  ///
  /// In en, this message translates to:
  /// **'Disconnect the repository?'**
  String get disconnectQuestion;

  /// No description provided for @disconnectHelp.
  ///
  /// In en, this message translates to:
  /// **'This device forgets the repository. Tasks on the server do not change. The SSH key and the token stay.'**
  String get disconnectHelp;

  /// No description provided for @alsoDeleteTasks.
  ///
  /// In en, this message translates to:
  /// **'Also delete tasks from this device'**
  String get alsoDeleteTasks;

  /// No description provided for @alsoDeleteTasksHelp.
  ///
  /// In en, this message translates to:
  /// **'The list, the archive and their copies. This cannot be undone.'**
  String get alsoDeleteTasksHelp;

  /// No description provided for @unsentTasks.
  ///
  /// In en, this message translates to:
  /// **'Some tasks may not have been sent. They will be lost.'**
  String get unsentTasks;

  /// No description provided for @deleteAllTasks.
  ///
  /// In en, this message translates to:
  /// **'Delete all tasks'**
  String get deleteAllTasks;

  /// No description provided for @deleteAllTasksQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete all tasks from this device?'**
  String get deleteAllTasksQuestion;

  /// No description provided for @disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// No description provided for @allTasksDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks are deleted from this device'**
  String get allTasksDeleted;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @shareSettings.
  ///
  /// In en, this message translates to:
  /// **'Share Settings'**
  String get shareSettings;

  /// No description provided for @settingsNotShared.
  ///
  /// In en, this message translates to:
  /// **'Saved filters are only on this device'**
  String get settingsNotShared;

  /// No description provided for @settingsAreShared.
  ///
  /// In en, this message translates to:
  /// **'Saved filters are the same on all devices'**
  String get settingsAreShared;

  /// No description provided for @settingsCanBeShared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 setting is} other{{count} settings are}} only on this device'**
  String settingsCanBeShared(int count);

  /// No description provided for @shareSettingsQuestion.
  ///
  /// In en, this message translates to:
  /// **'Share settings with your devices?'**
  String get shareSettingsQuestion;

  /// No description provided for @shareSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Settings are moved to {file} next to tasks and synchronized with them. New filters, Task Rate and Default Estimate will be shared too.'**
  String shareSettingsHelp(String file);

  /// No description provided for @settingsShared.
  ///
  /// In en, this message translates to:
  /// **'Settings are shared'**
  String get settingsShared;

  /// No description provided for @settingsWillBeMerged.
  ///
  /// In en, this message translates to:
  /// **'Settings shared by all devices will be merged'**
  String get settingsWillBeMerged;
}

class _TextsDelegate extends LocalizationsDelegate<Texts> {
  const _TextsDelegate();

  @override
  Future<Texts> load(Locale locale) {
    return SynchronousFuture<Texts>(lookupTexts(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_TextsDelegate old) => false;
}

Texts lookupTexts(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return TextsEn();
  }

  throw FlutterError(
    'Texts.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
