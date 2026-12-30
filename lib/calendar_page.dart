import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/calendar_grid.dart';
import 'package:tasukami/calendar_provider.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami/period_row.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/selection_bar.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_gestures.dart';
import 'package:tasukami/task_text.dart';
import 'package:tasukami/task_tile.dart';
import 'package:tasukami/time_label.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows a calendar and the schedule of the chosen day.
class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelecting = ref.watch(
      selectionProvider.select((state) => state != null),
    );
    return Scaffold(
      body: EdgeGuard(
        child: PageBody(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: isSelecting
                      ? const SelectionBar()
                      : const _CalendarHeader(),
                ),
              ),
              const SliverToBoxAdapter(child: _Calendar()),
              ..._buildSchedule(context, ref),
              // The last task must not be under the button.
              const SliverPadding(padding: EdgeInsets.only(bottom: 88)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSchedule(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final theme = Theme.of(context);
    final day = ref.watch(calendarDayProvider);
    final (:due, :repetitions, :starts) = ref.watch(dayScheduleProvider);
    final (:done, :count) = ref.watch(dayProgressProvider);

    Widget title(String text, {String? details}) => SliverPadding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      sliver: SliverToBoxAdapter(
        child: Semantics(
          header: true,
          // The details go to the next line if the font is large.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            children: [
              Text(text, style: theme.textTheme.titleSmall),
              if (details != null)
                Text(
                  details,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    Widget tasks(List<TaskEntry> entries, Widget Function(TaskEntry) build) =>
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.builder(
            itemCount: entries.length,
            itemBuilder: (_, index) => Padding(
              key: ValueKey(entries[index]),
              padding: const EdgeInsets.only(bottom: 8),
              child: build(entries[index]),
            ),
          ),
        );

    return [
      title(
        dateLabel(context, day),
        details: count == 0 ? null : texts.tasksDone(done, count),
      ),
      if (due.isEmpty && repetitions.isEmpty && starts.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: CatMessage(mood: CatMood.asleep, title: texts.nothingPlanned),
        ),
      tasks(due, TaskTile.new),
      tasks(repetitions, _RepetitionTile.new),
      if (starts.isNotEmpty) ...[
        title(texts.starts),
        tasks(starts, TaskTile.new),
      ],
    ];
  }
}

class _CalendarHeader extends ConsumerWidget {
  const _CalendarHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(calendarPeriodProvider);
    final day = ref.read(calendarDayProvider.notifier);
    return PeriodRow(
      period: period,
      kinds: const [PeriodKind.month, PeriodKind.week, PeriodKind.day],
      hasMenu: ref.setting(AppSettings.periodSwitch) == PeriodSwitch.menu,
      onKind: (kind) => ref
          .read(settingsProvider.notifier)
          .set(AppSettings.calendarPeriod, kind),
      onMove: (step) => day.move(step, period: period),
      onToday: () => day.choose(TaskDate(DateTime.now())),
    );
  }
}

/// The grid with gestures.
class _Calendar extends ConsumerWidget {
  const _Calendar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(calendarPeriodProvider);
    if (period.kind == PeriodKind.day) return const SizedBox.shrink();
    final day = ref.read(calendarDayProvider.notifier);
    void setKind(PeriodKind kind) => ref
        .read(settingsProvider.notifier)
        .set(AppSettings.calendarPeriod, kind);
    final hasPull = ref.setting(AppSettings.pullPeriod);
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final speed = details.primaryVelocity ?? 0;
        if (speed != 0) day.move(speed < 0 ? 1 : -1, period: period);
      },
      onVerticalDragEnd: !hasPull
          ? null
          : (details) {
              final speed = details.primaryVelocity ?? 0;
              if (speed != 0) {
                setKind(speed > 0 ? PeriodKind.month : PeriodKind.week);
              }
            },
      child: ColoredBox(
        color: Colors.transparent,
        child: CalendarGrid(
          period: period,
          firstWeekday: ref.watch(firstWeekdayProvider),
          chosen: ref.watch(calendarDayProvider),
          counts: ref.watch(calendarCountsProvider),
          onChosen: day.choose,
        ),
      ),
    );
  }
}

/// A task that will appear on this day. It can not be completed yet.
class _RepetitionTile extends ConsumerWidget {
  final TaskEntry entry;

  const _RepetitionTile(this.entry);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = entry.task;
    final text = task.content.value;
    final time = task.time;
    return Opacity(
      opacity: 0.6,
      child: Card(
        child: ListTile(
          leading: Icon(
            Icons.repeat,
            semanticLabel: Texts.of(context).futureRepetition,
          ),
          title: TaskText(text.isEmpty ? entry.line : text, maxLines: 3),
          subtitle: time == null ? null : Text(timeLabel(context, time)),
          onTap: () => ref.read(taskActionsProvider).openForm(entry),
        ),
      ),
    );
  }
}
