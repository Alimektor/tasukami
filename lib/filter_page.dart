import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/tag_filter.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Filters and sorts tasks with checkboxes or as text. Nothing changes in the
/// list until the user applies it.
///
/// It changes the text of the search field. The chosen filter stays.
class FilterPage extends ConsumerStatefulWidget {
  const FilterPage({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => const FilterPage(),
    ),
  );

  @override
  ConsumerState<FilterPage> createState() => _FilterPageState();
}

class _FilterPageState extends ConsumerState<FilterPage> {
  late final _query = TextEditingController(
    text: ref.read(filterProvider).query,
  );

  /// The order without `sort by` in the query: from the chosen filter or from
  /// the settings.
  late final _defaultSorting =
      ref.read(chosenFilterProvider)?.filter?.sorting ??
      ref.read(settingsProvider).of(AppSettings.sorting);

  /// Is `null` if the query has an [_error].
  TaskFilter? _filter;

  /// Is `null` if checkboxes can not show conditions of the query.
  TagFilter? _tags;
  String? _error;

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _parse() {
    try {
      final filter = TaskFilter.parse(_query.text);
      _filter = filter;
      _tags = TagFilter.tryParse(filter.condition);
      _error = null;
    } on FormatException catch (error) {
      _filter = null;
      _tags = null;
      _error = error.message;
    }
  }

  void _setQuery(String query) => setState(() {
    _query.text = query;
    _parse();
  });

  void _change(FilterKind kind, FilterGroup group) {
    final tags = _tags!.withGroup(kind, group);
    // Checkboxes change only conditions, so the order is kept.
    _setQuery(TaskFilter.parse(tags.query).queryWith(_filter?.sorting));
  }

  void _apply() {
    ref.read(filterProvider.notifier).setQuery(_query.text.trim());
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    Tab tab(IconData icon, String name) => Tab(
      icon: Tooltip(
        message: name,
        child: Icon(icon, semanticLabel: name),
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.pop(context),
      },
      child: Focus(
        autofocus: true,
        child: DefaultTabController(
          length: 5,
          child: Scaffold(
            appBar: AppBar(
              leading: const CloseButton(),
              title: Text(texts.filter),
              actions: [
                FilledButton(
                  onPressed: _error == null ? _apply : null,
                  child: Text(texts.apply),
                ),
                const SizedBox(width: 16),
              ],
              bottom: TabBar(
                tabs: [
                  tab(Icons.alternate_email, texts.contexts),
                  tab(Icons.folder_outlined, texts.projects),
                  tab(Icons.flag_outlined, texts.priority),
                  tab(Icons.sort, texts.sort),
                  tab(Icons.code, texts.query),
                ],
              ),
            ),
            body: PageBody(
              child: TabBarView(
                children: [
                  for (final kind in FilterKind.values) _buildKind(kind),
                  _buildSorting(),
                  _buildQuery(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKind(FilterKind kind) {
    final texts = Texts.of(context);
    final tags = _tags;
    final group = (tags ?? const TagFilter())[kind];
    final (:projects, :contexts) = ref.watch(tagsProvider);
    final entries = ref.watch(taskListProvider).value ?? const <TaskEntry>[];
    final (title, none, known) = switch (kind) {
      FilterKind.context => (
        texts.contexts,
        texts.noContext,
        {for (final tag in contexts) conditionOf(tag): tag.substring(1)},
      ),
      FilterKind.project => (
        texts.projects,
        texts.noProject,
        {for (final tag in projects) conditionOf(tag): tag.substring(1)},
      ),
      FilterKind.priority => (
        texts.priority,
        texts.noPriority,
        {
          for (final priority in Priority.values)
            if (priority != Priority.noPriority &&
                (priority.index <= Priority.D.index ||
                    entries.any((entry) => entry.task.priority == priority)))
              '(${priority.code})': priority.code,
        },
      ),
    };
    // Case is ignored in filters, so it is ignored here too.
    final names = {
      for (final MapEntry(:key, :value) in known.entries)
        key.toLowerCase(): (condition: key, name: value),
    };
    for (final value in group.values) {
      if (value == kind.none) continue;
      names.putIfAbsent(
        value.toLowerCase(),
        () => (condition: value, name: value),
      );
    }
    names[kind.none] = (condition: kind.none, name: none);
    final selected = {for (final value in group.values) value.toLowerCase()};

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        if (tags == null)
          Builder(
            builder: (context) => ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(texts.editInQuery),
              onTap: () => DefaultTabController.of(context).animateTo(4),
            ),
          ),
        SwitchListTile(
          title: Text(texts.invertFilter),
          subtitle: Text(texts.invertFilterHelp),
          value: group.isInverted,
          onChanged: tags == null
              ? null
              : (value) =>
                    _change(kind, (values: group.values, isInverted: value)),
        ),
        const Divider(),
        for (final MapEntry(:key, value: (:condition, :name)) in names.entries)
          CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(name),
            value: selected.contains(key),
            onChanged: tags == null
                ? null
                : (value) => _change(kind, (
                    values: {
                      for (final other in group.values)
                        if (other.toLowerCase() != key) other,
                      if (value!) condition,
                    },
                    isInverted: group.isInverted,
                  )),
          ),
      ],
    );
  }

  Widget _buildSorting() {
    final texts = Texts.of(context);
    final labels = AppSettings.sorting.labels;
    final filter = _filter;
    return RadioGroup<TaskSorting?>(
      groupValue: filter?.sorting,
      onChanged: (value) => _setQuery(filter!.queryWith(value)),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final (value, label) in [
            (null, texts.sortDefault(labels[_defaultSorting]!(texts))),
            for (final MapEntry(key: value, value: label) in labels.entries)
              (value, label(texts)),
          ])
            RadioListTile<TaskSorting?>(
              value: value,
              // An invalid query can not be changed here.
              enabled: filter != null,
              title: Text(label),
            ),
        ],
      ),
    );
  }

  Widget _buildQuery() {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          key: const ValueKey('query'),
          controller: _query,
          minLines: 1,
          maxLines: 5,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _error == null ? _apply() : null,
          decoration: InputDecoration(
            labelText: texts.query,
            errorText: _error,
            errorMaxLines: 3,
          ),
          onChanged: (_) => setState(_parse),
        ),
        const SizedBox(height: 16),
        for (final (example, meaning) in [
          ('today | overdue', texts.queryDates),
          ('+home & @phone', texts.queryAnd),
          ('!+work', texts.queryNot),
          ('(A)  pri:A-C', texts.queryPriority),
          ('important', texts.queryImportant),
          ('due before: +7d', texts.queryDue),
          ('7 days', texts.queryDays),
          ('this week  this month', texts.queryPeriods),
          ('rec:  est:  due:', texts.queryField),
          ('daily  weekly', texts.queryRepetitions),
          ('no due  no project', texts.queryNone),
          ('+home*', texts.queryWildcard),
          ('milk  "today"', texts.queryText),
          ('done  all', texts.queryDone),
          ('today sort by priority', texts.querySort),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    example,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                Expanded(flex: 3, child: Text(meaning)),
              ],
            ),
          ),
      ],
    );
  }
}
