import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/day_plan.dart';
import 'package:tasukami/duration_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/stats/shared_stats.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_text.dart';
import 'package:tasukami/task_tile.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Lets the user choose tasks for today and shows whether they fit.
class DayPlanPage extends ConsumerStatefulWidget {
  const DayPlanPage({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (context) => const DayPlanPage()),
  );

  @override
  ConsumerState<DayPlanPage> createState() => _DayPlanPageState();
}

class _DayPlanPageState extends ConsumerState<DayPlanPage> {
  final Set<TaskEntry> _changed = {};

  void _toggle(TaskEntry entry) => setState(() {
    if (!_changed.remove(entry)) _changed.add(entry);
  });

  void _toggleAll(DayPlan plan, List<TaskEntry> entries) {
    final areChosen = entries.every(plan.chosen.contains);
    setState(() {
      for (final entry in entries) {
        if (plan.chosen.contains(entry) != areChosen) continue;
        if (!_changed.remove(entry)) _changed.add(entry);
      }
    });
  }

  void _apply(DayPlan plan) {
    Navigator.pop(context);
    ref.read(taskActionsProvider).moveToToday(plan.chosen);
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final estimate = ref.watch(statsTimeProvider(AppSettings.defaultEstimate));
    final plan = DayPlan.of(
      ref.watch(taskListProvider).value ?? const [],
      changed: _changed,
      estimate: estimate,
    );
    return Scaffold(
      appBar: AppBar(title: Text(texts.dayPlan)),
      body: PageBody(
        child: plan.isEmpty
            ? CatMessage(mood: CatMood.happy, title: texts.nothingToPlan)
            : Column(
                children: [
                  Expanded(child: _buildList(context, plan)),
                  _Summary(plan, onApply: () => _apply(plan)),
                ],
              ),
      ),
    );
  }

  Widget _buildList(BuildContext context, DayPlan plan) {
    final texts = Texts.of(context);
    return CustomScrollView(
      slivers: [
        if (plan.overdue.isNotEmpty) ...[
          _buildTitle(
            context,
            texts.sectionCount(texts.overdue, plan.overdue.length),
            checkbox: Checkbox(
              semanticLabel: texts.chooseAllOverdue,
              tristate: true,
              value: switch (plan.overdue.where(plan.chosen.contains).length) {
                0 => false,
                final count when count == plan.overdue.length => true,
                _ => null,
              },
              onChanged: (_) => _toggleAll(plan, plan.overdue),
            ),
          ),
          _buildChoices(plan, plan.overdue),
        ],
        if (plan.today.isNotEmpty) ...[
          _buildTitle(
            context,
            texts.sectionCount(texts.today, plan.today.length),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.separated(
              itemCount: plan.today.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) => TaskTile(plan.today[index]),
            ),
          ),
        ],
        if (plan.undated.isNotEmpty) ...[
          _buildTitle(
            context,
            texts.sectionCount(texts.noDate, plan.undated.length),
          ),
          _buildChoices(plan, plan.undated),
        ],
        const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
      ],
    );
  }

  Widget _buildTitle(BuildContext context, String text, {Widget? checkbox}) =>
      SliverToBoxAdapter(
        child: Padding(
          // The checkbox is above the ones of tasks.
          padding: const EdgeInsets.fromLTRB(24, 16, 32, 8),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              ?checkbox,
            ],
          ),
        ),
      );

  Widget _buildChoices(DayPlan plan, List<TaskEntry> entries) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    sliver: SliverList.separated(
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final entry = entries[index];
        return _Choice(
          entry,
          isChosen: plan.chosen.contains(entry),
          onTap: () => _toggle(entry),
        );
      },
    ),
  );
}

/// A task that can be moved to today.
class _Choice extends StatelessWidget {
  final TaskEntry entry;
  final bool isChosen;
  final VoidCallback onTap;

  const _Choice(this.entry, {required this.isChosen, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final task = entry.task;
    final text = task.content.value;
    final details = [
      if (task.due case final due?) dateLabel(context, due.date),
      if (task.est case final est?)
        durationLabel(Texts.of(context), est.duration),
      for (final project in task.projects) '$project',
    ];
    return Card(
      child: CheckboxListTile(
        value: isChosen,
        onChanged: (_) => onTap(),
        title: TaskText(text.isEmpty ? entry.line : text, maxLines: 3),
        subtitle: details.isEmpty ? null : Text(details.join(' · ')),
      ),
    );
  }
}

/// Time of the plan, and the button that changes dates.
class _Summary extends ConsumerWidget {
  final DayPlan plan;
  final VoidCallback onApply;

  const _Summary(this.plan, {required this.onApply});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final theme = Theme.of(context);
    final rate = ref.watch(statsTimeProvider(AppSettings.taskRate));
    final left = rate - plan.load;
    final count = plan.chosen.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            texts.plannedTime(
              durationLabel(texts, plan.load),
              durationLabel(texts, rate),
            ),
          ),
          Text(
            left.isNegative
                ? texts.timeOver(durationLabel(texts, -left))
                : texts.timeLeft(durationLabel(texts, left)),
            style: theme.textTheme.titleMedium?.copyWith(
              color: left.isNegative ? theme.colorScheme.error : null,
            ),
          ),
          FilledButton(
            onPressed: count == 0 ? null : onApply,
            child: Text(texts.moveTasksToToday(count)),
          ),
        ],
      ),
    );
  }
}
