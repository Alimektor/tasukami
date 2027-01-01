import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/reminders/reminder_title.dart';
import 'package:tasukami/task_markdown.dart';

void main() {
  /// Parts as "text:signs", to compare them easily.
  List<String> parts(String text) => [
    for (final part in parseMarkdown(text))
      [
        part.text,
        if (part.isBold) 'bold',
        if (part.isItalic) 'italic',
        if (part.isStruck) 'struck',
        if (part.isCode) 'code',
        ?part.link?.toString(),
      ].join('|'),
  ];

  test('reads signs around words', () {
    expect(parts('Buy **cat food** now'), ['Buy ', 'cat food|bold', ' now']);
    expect(parts('*a b*, _c_ ~~d e~~'), [
      'a b|italic',
      ', ',
      'c|italic',
      ' ',
      'd e|struck',
    ]);
    expect(parts('**a *b* c**'), ['a |bold', 'b|bold|italic', ' c|bold']);
    expect(parts('Молоко **кошке**'), ['Молоко ', 'кошке|bold']);
  });

  test('does not read signs in code', () {
    expect(parts('Run `rm **/*.tmp`'), ['Run ', 'rm **/*.tmp|code']);
  });

  test('reads links', () {
    expect(parts('Read https://dart.dev/guides?a=b now'), [
      'Read ',
      'dart.dev|https://dart.dev/guides?a=b',
      ' now',
    ]);
    expect(parts('[the _guide_](https://dart.dev/a_(b)).'), [
      'the |https://dart.dev/a_(b)',
      'guide|italic|https://dart.dev/a_(b)',
      '.',
    ]);
    expect(parts('https://dart.dev/a_b_c'), [
      'dart.dev|https://dart.dev/a_b_c',
    ]);
  });

  test('keeps other text', () {
    for (final text in [
      'No signs',
      'http://',
      '[a](ftp://b.c)',
      '[ ] box',
      '2*3*4',
      'snake_case_name',
      'a * b * c',
      '**',
      '****',
      '** a **',
      '*a',
      '`a',
      '~a~',
      'mask *.txt and *.md',
    ]) {
      expect(parts(text), [text], reason: text);
      expect(withoutMarkdown(text), text);
    }
    expect(parts(''), isEmpty);
  });

  test('a notification has no signs', () {
    expect(reminderTitle('(A) Buy **milk** due:2026-01-01'), 'Buy milk');
    expect(reminderTitle('+home'), '+home');
  });

  test('a long text without an end of a sign is fast', () {
    final watch = Stopwatch()..start();
    for (final sign in ['*', '**a', '_a ', '~~a', '[', '`']) {
      parseMarkdown(sign * 2000);
    }
    expect(watch.elapsedMilliseconds, lessThan(2000));
  });
}
