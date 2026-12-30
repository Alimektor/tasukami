import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/pins_provider.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  late ProviderContainer container;

  setUp(() async {
    container = ProviderContainer(
      overrides: [
        configStoreProvider.overrideWith(
          (ref) =>
              MemoryTaskStore("[filters]\nWork = '@work'\nHome = '@home'\n"),
        ),
        sharedStoreProvider.overrideWith((ref) => null),
      ],
    );
    addTearDown(container.dispose);
    await container.read(savedFiltersProvider.future);
  });

  PinsNotifier pins() => container.read(pinsProvider.notifier);
  List<String> shown() => [
    for (final (:pin, query: _) in container.read(pinnedFiltersProvider))
      pin.id,
  ];

  // Names of filters are the same in any case, as in the library.
  test(
    'a filter stays pinned and chosen with a name in another case',
    () async {
      pins()
        ..add(Pin.filter('Work'))
        ..add(Pin.filter('Home'));
      container.read(chosenPinProvider.notifier).choose(Pin.filter('Work'));
      final saved = container.read(savedFiltersProvider.notifier);
      expect(await saved.save('work', '@job'), isNull);

      expect(shown(), [':work', ':Home']);
      final chosen = container.read(chosenFilterProvider)!;
      expect(chosen.pin, Pin.filter('work'));
      expect(chosen.filter!.query, '@job');

      // It is the same pin for all changes.
      expect(pins().add(Pin.filter('work')), isTrue);
      expect(shown(), [':work', ':Home']);
      pins().reorder([Pin.filter('Home'), Pin.filter('work')]);
      expect(shown(), [':Home', ':work']);
      pins().remove(Pin.filter('WORK'));
      expect(shown(), [':Home']);
    },
  );

  test('a filter with a name in another case can be renamed', () async {
    pins().add(Pin.filter('work'));
    final chosen = container.read(chosenPinProvider.notifier)
      ..choose(Pin.filter('work'));
    final saved = container.read(savedFiltersProvider.notifier);
    final filter = container.read(savedFiltersProvider).value!.first;
    expect(await saved.rename(filter, 'Office'), isNull);
    pins().rename(Pin.filter('Work'), Pin.filter('Office'));
    chosen.rename(Pin.filter('Work'), Pin.filter('Office'));
    expect(shown(), [':Office']);
    expect(container.read(chosenFilterProvider)!.pin, Pin.filter('Office'));
  });

  test('tags in another case are different', () {
    pins()
      ..add(const Pin('+home'))
      ..add(const Pin('+Home'));
    expect(shown(), ['+home', '+Home']);
  });
}
