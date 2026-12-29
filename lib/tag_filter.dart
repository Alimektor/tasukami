/// What tasks can be filtered by with checkboxes.
enum FilterKind {
  context('no context'),
  project('no project'),
  priority('no priority');

  /// The condition for tasks without it.
  final String none;

  const FilterKind(this.none);
}

/// Selected conditions of one kind, for example `+home` or `(A)`.
typedef FilterGroup = ({Set<String> values, bool isInverted});

/// A part of the filter language that can be shown with checkboxes.
///
/// Conditions of one kind are joined with `|`, kinds are joined with `&`, and
/// an inverted kind starts with `!`: `(+home | +work) & !@phone`.
class TagFilter {
  static const FilterGroup _empty = (values: {}, isInverted: false);

  final Map<FilterKind, FilterGroup> _groups;

  const TagFilter([this._groups = const {}]);

  /// Returns `null` if [query] can not be shown with checkboxes.
  static TagFilter? tryParse(String query) => _Parser(query).parse();

  FilterGroup operator [](FilterKind kind) => _groups[kind] ?? _empty;

  TagFilter withGroup(FilterKind kind, FilterGroup group) =>
      TagFilter({..._groups, kind: group});

  /// The text of this filter. It is empty if nothing is selected.
  String get query => [
    for (final kind in FilterKind.values)
      if (this[kind] case (:final values, :final isInverted)
          when values.isNotEmpty)
        '${isInverted ? '!' : ''}'
            '${values.length == 1 ? values.single : '(${values.join(' | ')})'}',
  ].join(' & ');
}

/// Returns a condition for [tag], which has its sign. Characters that have a
/// meaning in filters are replaced with a wildcard.
String conditionOf(String tag) => tag.replaceAll(RegExp(r'[&|()"]'), '*');

class _Parser {
  static final _space = RegExp(r'\s*');
  static final _tag = RegExp(r'[+@][^\s&|()"]+');
  static final _priority = RegExp(r'\([A-Z]\)(?=[\s&|)!]|$)');
  static final _none = RegExp(
    r'no\s+(context|project|priority)(?=\s*(?:[&|)]|$))',
    caseSensitive: false,
  );

  final String _text;
  int _position = 0;

  _Parser(this._text);

  TagFilter? parse() {
    if (_text.trim().isEmpty) return const TagFilter();
    // A single group can be without parentheses.
    final values = _values();
    if (values != null && _isAtEnd) {
      return _add(const TagFilter(), values, isInverted: false);
    }

    _position = 0;
    TagFilter? filter = const TagFilter();
    do {
      final isInverted = _take('!') != null;
      final group = _group();
      if (group == null) return null;
      filter = _add(filter!, group, isInverted: isInverted);
      if (filter == null) return null;
      if (_take('&') != null && _isAtEnd) return null;
    } while (!_isAtEnd);
    return filter;
  }

  /// Returns `null` if values are of different kinds, or if [filter] already
  /// has this kind.
  static TagFilter? _add(
    TagFilter filter,
    Set<String> values, {
    required bool isInverted,
  }) {
    final kinds = values.map(_kindOf).toSet();
    if (kinds.length > 1 || filter[kinds.single].values.isNotEmpty) return null;
    return filter.withGroup(kinds.single, (
      values: values,
      isInverted: isInverted,
    ));
  }

  static FilterKind _kindOf(String value) => switch (value[0]) {
    '@' => FilterKind.context,
    '+' => FilterKind.project,
    '(' => FilterKind.priority,
    _ => FilterKind.values.firstWhere((kind) => kind.none == value),
  };

  Set<String>? _group() {
    if (_value() case final value?) return {value};
    if (_take('(') == null) return null;
    final values = _values();
    return _take(')') == null ? null : values;
  }

  Set<String>? _values() {
    final values = <String>{};
    do {
      final value = _value();
      if (value == null) return null;
      values.add(value);
    } while (_take('|') != null);
    return values;
  }

  String? _value() =>
      _take(_priority) ??
      _take(_tag) ??
      _take(_none)?.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  bool get _isAtEnd {
    _skipSpace();
    return _position == _text.length;
  }

  void _skipSpace() => _position = _space.matchAsPrefix(_text, _position)!.end;

  String? _take(Pattern pattern) {
    _skipSpace();
    final match = pattern.matchAsPrefix(_text, _position);
    if (match == null) return null;
    _position = match.end;
    return match[0];
  }
}
