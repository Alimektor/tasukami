import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/task_edit.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  final today = TaskDate.parse('2026-01-01'); // Thursday.

  test('changes fields and keeps the order of others', () {
    final task = TaskItem.parse('2026-01-01 Buy +home due:2026-01-05 food a:b');
    String change(TaskItem Function(TaskItem task) change) => '${change(task)}';
    final time = TimeField(hour: 9, minute: 0);

    expect(
      change((task) => task.withDueDate(today)),
      '2026-01-01 Buy +home due:2026-01-01 food a:b',
    );
    expect(
      change((task) => task.withTime(time).withDueDate(null)),
      '2026-01-01 Buy +home food a:b',
    );
    expect(
      change((task) => task.withField('est', EstField.parse('2h'))),
      endsWith('a:b est:2h'),
    );
    expect(
      '${TaskItem.parse('A').withTime(time)}',
      'A due:${TaskDate(DateTime.now())} time:09:00',
    );
  });

  test('adds everything from a typed text', () {
    final task = TaskItem.parse('(A) Buy food +home due:2026-01-05');
    expect('${task.withText('Buy food')}', '$task');
    expect(
      '${task.withText('Buy milk +home @shop due:2026-01-06')}',
      '(A) Buy milk +home due:2026-01-06 @shop',
    );
    expect('${task.withText('(B) Buy food')}', startsWith('(B) Buy food'));
    expect(
      '${TaskItem.parse('x 2026-01-02 2026-01-01 Buy').withText('Sell')}',
      'x 2026-01-02 2026-01-01 Sell',
    );
    expect('${TaskItem.parse('').withText('Buy +home')}', 'Buy +home');
  });

  test('replaces a word with a date or time after a space', () {
    ({String text, int cursor})? replace(String text, [int? cursor]) =>
        replaceDateWord(text, cursor ?? text.length, today: today);

    expect(replace('Call due:tomorrow '), (
      text: 'Call due:2026-01-02 ',
      cursor: 20,
    ));
    expect(replace('Call t:sat mom', 11), (
      text: 'Call t:2026-01-03 mom',
      cursor: 18,
    ));
    expect(replace('Call time:6:30pm mom', 17), (
      text: 'Call time:18:30 mom',
      cursor: 16,
    ));
    for (final text in [
      'time:6pm',
      'time:25:00 ',
      'time:18:00 ',
      'due:tomorrow',
      'due:never ',
      'Read "Tomorrow Never Dies" tomorrow ',
      'adue:today ',
      'due:2026-01-02 ',
      '',
    ]) {
      expect(replace(text), isNull, reason: text);
    }
  });

  test('finds a tag that is being typed', () {
    expect(tagAt('Buy +ho', 7), (word: '+ho', start: 4));
    expect(tagAt('@', 1), (word: '@', start: 0));
    expect(tagAt('Buy +home now', 6), (word: '+h', start: 4));
    for (final text in ['me@home', 'Buy ', '']) {
      expect(tagAt(text, text.length), isNull, reason: text);
    }
  });
}
