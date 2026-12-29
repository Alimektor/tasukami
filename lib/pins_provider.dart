import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/tag_filter.dart';

/// A saved filter, project or context above the list. It is stored as [id]:
/// a tag with its sign, or the name of a saved filter after ":".
extension type const Pin(String id) {
  factory Pin.filter(String name) => Pin(':$name');

  bool get isFilter => id.startsWith(':');

  String get name => id.substring(1);
}

/// A [pin] with the text of its filter.
typedef PinnedFilter = ({Pin pin, String query});

final pinsProvider = NotifierProvider<PinsNotifier, List<Pin>>(
  PinsNotifier.new,
);

/// Pins that can be used now. A filter can be deleted, also in `tasu`.
final pinnedFiltersProvider = Provider<List<PinnedFilter>>((ref) {
  final saved = ref.watch(savedFiltersProvider).value ?? const [];
  return [
    for (final pin in ref.watch(pinsProvider))
      if (!pin.isFilter)
        (pin: pin, query: conditionOf(pin.id))
      else
        for (final filter in saved)
          if (filter.name == pin.name) (pin: pin, query: filter.query),
  ];
});

class PinsNotifier extends Notifier<List<Pin>> {
  static const max = 10;

  @override
  List<Pin> build() => [
    for (final id
        in ref
                .watch(preferencesProvider)
                ?.getStringList(SettingsNotifier.pins) ??
            const <String>[])
      if (id.length > 1) Pin(id),
  ];

  /// Returns whether there was a place for [pin].
  bool add(Pin pin) {
    // Pins of deleted filters do not take a place.
    final saved = ref.read(savedFiltersProvider).value ?? const [];
    final names = {for (final filter in saved) filter.name};
    final used = {
      for (final other in state)
        if (!other.isFilter || names.contains(other.name)) other,
    };
    if (used.contains(pin)) return true;
    if (used.length >= max) return false;
    _set([...state.where(used.contains), pin]);
    return true;
  }

  void remove(Pin pin) => _set([
    for (final other in state)
      if (other != pin) other,
  ]);

  /// Is called when something pinned is renamed.
  void rename(Pin pin, Pin renamed) {
    if (state.contains(pin)) {
      _set(
        {for (final other in state) other == pin ? renamed : other}.toList(),
      );
    }
  }

  void _set(List<Pin> pins) {
    state = pins;
    ref.read(preferencesProvider)?.setStringList(SettingsNotifier.pins, [
      for (final pin in pins) pin.id,
    ]);
  }
}
