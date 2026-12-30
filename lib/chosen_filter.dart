import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/tag_filter.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// A saved filter, project or context that can be chosen or pinned above the
/// list. It is stored as [id]: a tag with its sign, or the name of a saved
/// filter after ":".
extension type const Pin(String id) {
  factory Pin.filter(String name) => Pin(':$name');

  bool get isFilter => id.startsWith(':');

  String get name => id.substring(1);

  /// Whether both are the same. Case of names of saved filters is ignored, as in
  /// [SavedFilters].
  bool isSame(Pin other) =>
      isFilter ? id.toLowerCase() == other.id.toLowerCase() : id == other.id;
}

extension PinnedFilters on Iterable<SavedFilter> {
  /// The filter of [pin], or `null` if it was deleted.
  SavedFilter? of(Pin pin) =>
      where((filter) => Pin.filter(filter.name).isSame(pin)).firstOrNull;
}

/// What the user has chosen in the side menu or above the list. The text in the
/// search field is added to it.
final chosenPinProvider = NotifierProvider<ChosenPinNotifier, Pin?>(
  ChosenPinNotifier.new,
);

class ChosenPinNotifier extends Notifier<Pin?> {
  static const _last = LastFilterPart(SettingsNotifier.lastPin);

  @override
  Pin? build() {
    final id = _last.restore(ref);
    return id == null || id.length < 2 ? null : Pin(id);
  }

  void choose(Pin? pin) {
    state = pin;
    _last.save(ref, pin?.id);
  }

  /// Is called when something is renamed.
  void rename(Pin pin, Pin renamed) {
    if (state?.isSame(pin) ?? false) choose(renamed);
  }
}

/// The chosen [pin] with its filter, or with an [error] if the text of a saved
/// filter is invalid.
typedef ChosenFilter = ({Pin pin, TaskFilter? filter, String? error});

/// Is `null` if nothing is chosen, or if the saved filter was deleted.
final chosenFilterProvider = Provider<ChosenFilter?>((ref) {
  var pin = ref.watch(chosenPinProvider);
  if (pin == null) return null;
  final String query;
  if (pin.isFilter) {
    final saved = ref.watch(savedFiltersProvider).value ?? const [];
    final filter = saved.of(pin);
    if (filter == null) return null;
    pin = Pin.filter(filter.name);
    query = filter.query;
  } else {
    query = conditionOf(pin.id);
  }
  try {
    return (pin: pin, filter: TaskFilter.parse(query), error: null);
  } on FormatException catch (error) {
    return (pin: pin, filter: null, error: error.message);
  }
});
