import 'package:material_ui/material_ui.dart';
import 'package:tasukami/duration_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami_core/tasukami_core.dart' show EstField;

typedef Label = String Function(Texts texts);

/// One setting of the application.
///
/// To add a setting, create it in `AppSettings` and add it to a menu. Storing,
/// showing and searching do not depend on the setting.
sealed class Setting<T> {
  /// The name in the storage. Do not change it, or the value will be lost.
  final String key;
  final T defaultValue;
  final Label title;

  /// An explanation, if the title is not enough.
  final Label? help;

  const Setting(this.key, this.defaultValue, {required this.title, this.help});

  /// Returns `null` if [text] is not valid, for example after an update.
  T? decode(String text);

  String encode(T value);

  /// Returns [value] for the user.
  String labelOf(T value, Texts texts);
}

/// One of several values. [labels] are in the order of the menu.
final class ChoiceSetting<T extends Enum> extends Setting<T> {
  final Map<T, Label> labels;

  const ChoiceSetting(
    super.key,
    super.defaultValue, {
    required super.title,
    super.help,
    required this.labels,
  });

  @override
  T? decode(String text) => labels.keys.asNameMap()[text];

  @override
  String encode(T value) => value.name;

  @override
  String labelOf(T value, Texts texts) => labels[value]!(texts);
}

final class SwitchSetting extends Setting<bool> {
  const SwitchSetting(
    super.key,
    super.defaultValue, {
    required super.title,
    super.help,
  });

  @override
  bool? decode(String text) => bool.tryParse(text);

  @override
  String encode(bool value) => '$value';

  @override
  String labelOf(bool value, Texts texts) => value ? texts.on : texts.off;
}

final class TimeSetting extends Setting<TimeOfDay> {
  const TimeSetting(
    super.key,
    super.defaultValue, {
    required super.title,
    super.help,
  });

  @override
  TimeOfDay? decode(String text) {
    if (text.split(':').map(int.tryParse).toList()
        case [final hour?, final minute?]
        when hour >= 0 && hour < 24 && minute >= 0 && minute < 60) {
      return TimeOfDay(hour: hour, minute: minute);
    }
    return null;
  }

  @override
  String encode(TimeOfDay value) =>
      '${value.hour}:${'${value.minute}'.padLeft(2, '0')}';

  @override
  String labelOf(TimeOfDay value, Texts texts) => encode(value);
}

/// Time in the format of the field "est:".
final class DurationSetting extends Setting<Duration> {
  /// The longest time that is allowed.
  final Duration? max;

  const DurationSetting(
    super.key,
    super.defaultValue, {
    required super.title,
    super.help,
    this.max,
  });

  @override
  Duration? decode(String text) {
    final value = EstField.tryParse(text)?.duration;
    final max = this.max;
    return value == null || (max != null && value > max) ? null : value;
  }

  @override
  String encode(Duration value) => EstField(value).value;

  @override
  String labelOf(Duration value, Texts texts) => durationLabel(texts, value);
}

/// One line of text after a [prefix] that does not change. An empty text means
/// [defaultValue].
final class LineSetting extends Setting<String> {
  static final _control = RegExp(r'[\x00-\x1F\x7F]');

  final String prefix;

  const LineSetting(
    super.key,
    super.defaultValue, {
    required super.title,
    super.help,
    this.prefix = '',
  });

  @override
  String? decode(String text) =>
      text.trim().isEmpty || text.contains(_control) ? null : text.trim();

  @override
  String encode(String value) => value.trim();

  @override
  String labelOf(String value, Texts texts) => '$prefix$value';
}

/// Text that has its own page, so it is not shown in menus.
final class TextSetting extends Setting<String> {
  final bool Function(String text) isValid;

  const TextSetting(String key, {required super.title, required this.isValid})
    : super(key, '');

  @override
  String? decode(String text) => isValid(text) ? text : null;

  @override
  String encode(String value) => value;

  @override
  String labelOf(String value, Texts texts) => value;
}
