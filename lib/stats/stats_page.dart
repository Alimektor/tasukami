import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/duration_label.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami/period_row.dart';
import 'package:tasukami/repetitions.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/stats/load_chart.dart';
import 'package:tasukami/stats/shared_stats.dart';
import 'package:tasukami/stats/stats.dart';
import 'package:tasukami/stats/stats_provider.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows how much is done and whether the rest fits into the time.
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  static const _maxDays = 5;

  void _openTasks(WidgetRef ref, String query) {
    // Numbers here are for all tasks.
    ref.read(chosenPinProvider.notifier).choose(null);
    ref.read(filterProvider.notifier).setQuery(query);
    ref.read(homeTabProvider.notifier).open(HomeTab.tasks);
  }

  /// Overdue tasks are added to today, so they are shown together.
  static String _queryOf(Period period) {
    final today = TaskDate(DateTime.now());
    final overdue = period.contains(today) ? '(overdue | ' : '';
    final end = overdue.isEmpty ? '' : ')';
    if (period.kind == PeriodKind.day) {
      return '${overdue}due:${period.start}$end';
    }
    final after = period.start.addDays(-1);
    final before = period.end.addDays(1);
    return '${overdue}due after:$after & due before:$before$end';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final period = ref.read(statsPeriodProvider.notifier);
    return Scaffold(
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            PeriodRow(
              period: stats.period,
              kinds: const [PeriodKind.week, PeriodKind.month, PeriodKind.year],
              onKind: (kind) => ref
                  .read(settingsProvider.notifier)
                  .set(AppSettings.statsPeriod, kind),
              onMove: period.move,
              onToday: () => period.show(null),
            ),
            const SizedBox(height: 16),
            if (ref.watch(taskListProvider).value case final entries?
                when entries.isEmpty && stats.isEmpty)
              SizedBox(
                height: 400,
                child: CatMessage(
                  mood: CatMood.asleep,
                  title: Texts.of(context).noStats,
                  text: Texts.of(context).noStatsHelp,
                ),
              )
            else ...[
              if (!stats.isPast) ...[
                _buildAnswer(context, stats),
                const SizedBox(height: 16),
              ],
              _buildWorkload(context, ref, stats),
              const SizedBox(height: 16),
              Row(
                spacing: 16,
                children: [
                  Expanded(child: _Number(Texts.of(context).done, stats.done)),
                  Expanded(child: _Number(Texts.of(context).left, stats.left)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAnswer(BuildContext context, Stats stats) {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    final fits = stats.fits;
    final overloaded = stats.overloaded;
    final numbers = texts.loadOfRate(
      durationLabel(texts, stats.total.load),
      durationLabel(texts, stats.total.rate),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            MergeSemantics(
              child: Row(
                spacing: 16,
                children: [
                  Cat(mood: fits ? CatMood.happy : CatMood.worried, size: 56),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fits ? texts.itFits : texts.tooMuch,
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          stats.isCurrent
                              ? texts.leftInPeriod(
                                  numbers,
                                  stats.period.kind.name,
                                )
                              : numbers,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (overloaded.isNotEmpty) ...[
              Text(texts.busyDays, style: theme.textTheme.titleSmall),
              for (final day in overloaded.take(_maxDays))
                Text(
                  '${dateLabel(context, day.period.start)}: '
                  '${durationLabel(texts, day.load)} '
                  '(+${durationLabel(texts, day.excess)})',
                ),
              if (overloaded.length > _maxDays)
                Text(texts.moreDays(overloaded.length - _maxDays)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWorkload(BuildContext context, WidgetRef ref, Stats stats) {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final estimate = ref.watch(statsTimeProvider(AppSettings.defaultEstimate));
    final hasRepetitions =
        ref.setting(AppSettings.countRepetitions) != RepetitionKind.none;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              stats.isPast ? texts.completedTime : texts.workload,
              style: theme.textTheme.titleMedium,
            ),
            LoadChart(
              loads: stats.bars,
              hasRate: !stats.isPast,
              onTap: stats.isPast
                  ? null
                  : (period) => _openTasks(ref, _queryOf(period)),
            ),
            if (!stats.isPast) ...[
              const SizedBox(height: 8),
              Text(
                texts.rateLine(
                  durationLabel(
                    texts,
                    ref.watch(statsTimeProvider(AppSettings.taskRate)),
                  ),
                ),
                style: small,
              ),
              if (stats.hasApproximate) Text(texts.approximate, style: small),
              if (hasRepetitions && stats.hasApproximate)
                Text(texts.calendarHasLess, style: small),
              if (stats.undated.count > 0)
                _Row(
                  '${texts.withoutDate}: '
                  '${texts.tasksCount(stats.undated.count)}, '
                  '${durationLabel(texts, stats.undated.load)}',
                  onTap: () => _openTasks(ref, 'no date'),
                ),
              if (stats.withoutEstimate > 0)
                _Row(
                  texts.withoutEstimate(
                    stats.withoutEstimate,
                    durationLabel(texts, estimate),
                  ),
                  onTap: () => _openTasks(ref, _unestimatedQuery(ref, stats)),
                ),
            ],
          ],
        ),
      ),
    );
  }

  static String _unestimatedQuery(WidgetRef ref, Stats stats) {
    // A task from an earlier period can be here because of its repetitions.
    final before = 'due before:${stats.period.end.addDays(1)}';
    return switch (ref.read(settingsProvider).of(AppSettings.workloadTasks)) {
      WorkloadTasks.everything => '!est:* & ($before | no date)',
      WorkloadTasks.completed => '!est:* & $before & all',
      WorkloadTasks.due => '!est:* & $before',
    };
  }
}

class _Row extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _Row(this.text, {required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    dense: true,
    title: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class _Number extends StatelessWidget {
  final String label;
  final int value;

  const _Number(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.titleSmall),
              Text('$value', style: theme.textTheme.headlineMedium),
            ],
          ),
        ),
      ),
    );
  }
}
