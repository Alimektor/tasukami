import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/archive_provider.dart';
import 'package:tasukami/calendar_provider.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/stats/shared_stats.dart';
import 'package:tasukami/stats/stats.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

final statsPeriodProvider = NotifierProvider<StatsPeriodNotifier, Period>(
  StatsPeriodNotifier.new,
);

class StatsPeriodNotifier extends Notifier<Period> {
  TaskDate? _day;

  @override
  Period build() => Period.of(
    ref.watchSetting(AppSettings.statsPeriod),
    _day ?? TaskDate(DateTime.now()),
    firstWeekday: ref.watch(firstWeekdayProvider),
  );

  /// Shows the period with [day], or the current one if it is `null`.
  void show(TaskDate? day) {
    _day = day;
    ref.invalidateSelf();
  }

  void move(int step) => show(state.dayOf(step));
}

final statsProvider = Provider.autoDispose<Stats>(
  (ref) => Stats.of(
    ref.watch(statsPeriodProvider),
    entries: ref.watch(taskListProvider).value ?? const [],
    archive: ref.watch(archiveProvider).value ?? const [],
    options: (
      rate: ref.watch(statsTimeProvider(AppSettings.taskRate)),
      estimate: ref.watch(statsTimeProvider(AppSettings.defaultEstimate)),
      days: ref.watchSetting(AppSettings.countDays),
      repetitions: ref.watchSetting(AppSettings.countRepetitions),
      tasks: ref.watchSetting(AppSettings.workloadTasks),
    ),
  ),
);
