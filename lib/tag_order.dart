import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/settings_provider.dart';

/// Projects and contexts with their signs, in the order of dragging. It is kept
/// on this device, because `TODO.txt` has no place for it.
final tagOrderProvider = NotifierProvider<TagOrderNotifier, List<String>>(
  TagOrderNotifier.new,
);

class TagOrderNotifier extends Notifier<List<String>> {
  @override
  List<String> build() =>
      ref
          .watch(preferencesProvider)
          ?.getStringList(SettingsNotifier.draggedTags) ??
      const [];

  /// Moves one of [tags], which are shown now. Others keep their places, so a
  /// project whose tasks are completed returns to its own one.
  void move(List<String> tags, int from, int to) {
    final moved = [...tags];
    moved.insert(to, moved.removeAt(from));
    var next = 0;
    final result = [
      for (final tag in state) tags.contains(tag) ? moved[next++] : tag,
    ];
    _set([...result, ...moved.skip(next)]);
  }

  void rename(String tag, String name) {
    if (!state.contains(tag)) return;
    _set({for (final other in state) other == tag ? name : other}.toList());
  }

  void _set(List<String> tags) {
    state = tags;
    ref
        .read(preferencesProvider)
        ?.setStringList(SettingsNotifier.draggedTags, tags);
  }
}
