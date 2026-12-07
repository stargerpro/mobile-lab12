import 'package:flutter_test/flutter_test.dart';
import 'package:people_book/data/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('an empty store gives the defaults', () async {
    final store = SettingsStore(await SharedPreferences.getInstance());

    expect(store.darkMode, isFalse);
    expect(store.pageSize, 20);
    expect(store.nationalities, isEmpty);
    final seed = store.seed;
    expect(seed, isNotEmpty);
    expect(store.seed, seed, reason: 'the created seed is saved and reused');
  });

  test('values written are read back by a second store', () async {
    final first = SettingsStore(await SharedPreferences.getInstance());
    await first.setPageSize(50);
    await first.setNationalities(['us', 'gb']);
    await first.setDarkMode(true);

    final second = SettingsStore(await SharedPreferences.getInstance());
    expect(second.pageSize, 50);
    expect(second.nationalities, ['us', 'gb']);
    expect(second.darkMode, isTrue);
  });

  test('reset removes the keys', () async {
    final store = SettingsStore(await SharedPreferences.getInstance());
    await store.setPageSize(10);
    await store.setSeed('abc');
    await store.reset();

    expect(store.pageSize, 20);
    expect(store.seed, isNot('abc'));
  });

  test('recent searches: newest first, no duplicates, five at most', () async {
    final store = SettingsStore(await SharedPreferences.getInstance());
    for (final q in ['a', 'b', 'c', 'd', 'e', 'f', 'B']) {
      await store.addRecentSearch(q);
    }
    expect(store.recentSearches, ['B', 'f', 'e', 'd', 'c']);
  });
}
