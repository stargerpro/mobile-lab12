import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:people_book/cubit/people_cubit.dart';
import 'package:people_book/data/favourites_db.dart';
import 'package:people_book/data/people_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:people_book/data/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

PeopleApi _api() => PeopleApi(
  client: MockClient(
    (_) async => http.Response.bytes(
      File('test/fixtures/people.json').readAsBytesSync(),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ),
  ),
);

late SettingsStore _settings;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'seed': 'lab12'});
    _settings = SettingsStore(await SharedPreferences.getInstance());
  });

  blocTest<PeopleCubit, PeopleState>(
    'load emits loading then loaded',
    build: () => PeopleCubit(_api(), _settings),
    act: (cubit) => cubit.load(),
    expect: () => [isA<PeopleLoading>(), isA<PeopleLoaded>()],
  );

  blocTest<PeopleCubit, PeopleState>(
    'an API error emits PeopleError',
    build: () => PeopleCubit(
      PeopleApi(
        client: MockClient((_) async => http.Response('{"error":"down"}', 200)),
      ),
      _settings,
    ),
    act: (cubit) => cubit.load(),
    expect: () => [isA<PeopleLoading>(), isA<PeopleError>()],
  );

  test('offline: a failed load shows the cached people', () async {
    sqfliteFfiInit();
    final db = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final online = PeopleCubit(_api(), _settings, cache: db);
    await online.load();
    await online.close();

    final offline = PeopleCubit(
      PeopleApi(
        client: MockClient((_) async => throw http.ClientException('x')),
      ),
      _settings,
      cache: db,
    );
    await offline.load();
    final state = offline.state as PeopleLoaded;
    expect(state.offline, isTrue);
    expect(state.people, hasLength(3));
    await offline.close();
    await db.close();
  });
}
