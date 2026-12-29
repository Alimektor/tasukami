import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/tag_filter.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  test('writes a query', () {
    var filter = const TagFilter();
    expect(filter.query, '');
    filter = filter.withGroup(FilterKind.project, (
      values: {'+home', '+work'},
      isInverted: false,
    ));
    expect(filter.query, '(+home | +work)');
    filter = filter.withGroup(FilterKind.context, (
      values: {'@phone'},
      isInverted: true,
    ));
    expect(filter.query, '!@phone & (+home | +work)');
  });

  test('reads queries that checkboxes can show', () {
    for (final (query, expected) in [
      ('', ''),
      ('  +home ', '+home'),
      ('+home | +work', '(+home | +work)'),
      ('(+home | +work) & !@phone', '!@phone & (+home | +work)'),
      ('+home @shop', '@shop & +home'),
      ('!(@a | No  Context)', '!(@a | no context)'),
      ('((A) | (B)) & no project', 'no project & ((A) | (B))'),
      ('!(A)', '!(A)'),
      ('(+home)', '+home'),
      ('+ho*', '+ho*'),
    ]) {
      final filter = TagFilter.tryParse(query);
      expect(filter?.query, expected, reason: query);
      // The library must understand it in the same way.
      TaskFilter.parse(filter!.query);
    }
  });

  test('does not read other queries', () {
    for (final query in [
      'today',
      'milk',
      '+a & +b',
      '+a | @b',
      '+a | +b & @c',
      '!!+a',
      '(+a',
      '+a &',
      '+a & (@b | today)',
      'no project today',
      'pri:A-C',
    ]) {
      expect(TagFilter.tryParse(query), isNull, reason: query);
    }
  });

  test('selects the same tasks after reading', () {
    final entries = [
      for (final line in ['A +a @x', '(A) B +b', 'C @y', '(B) D +a @y', 'E'])
        TaskItem.parse(line),
    ];
    bool matches(String query, TaskItem task) =>
        TaskFilter.parse(query).matches(TaskEntry('$task'));
    for (final query in [
      '+a | +b',
      '!@y (+a | no project)',
      '!((A) | no priority) & @y',
    ]) {
      final written = TagFilter.tryParse(query)!.query;
      for (final task in entries) {
        expect(
          matches(written, task),
          matches(query, task),
          reason: '$query: $task',
        );
      }
    }
  });

  test('makes a condition for a tag with special characters', () {
    final condition = conditionOf('+R&D');
    expect(condition, '+R*D');
    expect(TagFilter.tryParse(condition)!.query, condition);
  });
}
