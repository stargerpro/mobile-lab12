import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:people_book/data/favourites_db.dart';
import 'package:people_book/models/person.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Person _person(
  String uuid,
  String first, {
  String last = 'Smith',
  String nat = 'GB',
}) => Person(
  uuid: uuid,
  firstName: first,
  lastName: last,
  email: '$first@example.com',
  phone: '0123',
  city: 'Leeds',
  country: 'United Kingdom',
  postcode: 'LS1 1AA',
  nat: nat,
  age: 30,
  thumbnail: 't.jpg',
  picture: 'p.jpg',
  birthday: DateTime.utc(1996, 3, 14),
  latitude: -69.8246,
  longitude: 12.5,
);

void main() {
  sqfliteFfiInit();
  late FavouritesDb db;

  setUp(() async {
    db = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });
  tearDown(() => db.close());

  test(
    'all() returns newest first; adding the same person keeps count at 2',
    () async {
      await db.add(_person('a', 'Amelia'), savedAt: DateTime(2026, 1, 1));
      await db.add(_person('b', 'Lucas'), savedAt: DateTime(2026, 1, 2));
      await db.add(_person('a', 'Amelia'), savedAt: DateTime(2025, 1, 1));

      final all = await db.all();
      expect(all.map((p) => p.uuid), ['b', 'a']);
      expect(await db.count(), 2);
      expect(all.last.birthday, DateTime.utc(1996, 3, 14));
      expect(all.last.latitude, -69.8246);
    },
  );

  test('after remove, isFavourite is false', () async {
    await db.add(_person('a', 'Amelia'));
    expect(await db.isFavourite('a'), isTrue);

    await db.remove('a');
    expect(await db.isFavourite('a'), isFalse);
    expect(await db.count(), 0);
  });

  test('search uses LIKE ? and handles quotes', () async {
    await db.add(_person('a', 'Liam', last: "O'Brien"));
    await db.add(_person('b', 'Emma', last: 'Jensen'));

    expect((await db.search("o'bri")).single.uuid, 'a');
    expect((await db.search('emm')).single.uuid, 'b');
    expect(await db.search('zzz'), isEmpty);
  });

  test('updateNote saves and clears a note', () async {
    await db.add(_person('a', 'Amelia'));
    await db.updateNote('a', '  met at the conference ');
    expect((await db.all()).single.note, 'met at the conference');

    await db.updateNote('a', '');
    expect((await db.all()).single.note, isNull);
  });

  test(
    'a version 1 database upgrades to version 2 without losing rows',
    () async {
      final dir = await Directory.systemTemp.createTemp('people_book_test');
      final path = '${dir.path}/v1.db';
      // Build the database exactly as version 1 created it (no note column).
      final v1 = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (d, _) => d.execute('''
            CREATE TABLE favourites (
              uuid TEXT PRIMARY KEY, first_name TEXT NOT NULL, last_name TEXT NOT NULL,
              email TEXT NOT NULL, phone TEXT NOT NULL, city TEXT NOT NULL,
              country TEXT NOT NULL, postcode TEXT NOT NULL, nat TEXT NOT NULL,
              age INTEGER NOT NULL, thumbnail TEXT NOT NULL, picture TEXT NOT NULL,
              birthday TEXT NOT NULL, latitude REAL NOT NULL, longitude REAL NOT NULL,
              id_value TEXT, saved_at INTEGER NOT NULL)'''),
        ),
      );
      final row = _person('old', 'Olga').toMap()..remove('note');
      await v1.insert('favourites', {...row, 'saved_at': 1});
      await v1.close();

      final upgraded = await FavouritesDb.open(
        factory: databaseFactoryFfi,
        path: path,
      );
      expect((await upgraded.all()).single.firstName, 'Olga');
      await upgraded.updateNote('old', 'kept after upgrade');
      expect((await upgraded.all()).single.note, 'kept after upgrade');
      await upgraded.close();
      await dir.delete(recursive: true);
    },
  );

  test('stats by nationality and average age come from SQL', () async {
    await db.add(_person('a', 'A', nat: 'GB'));
    await db.add(_person('b', 'B', nat: 'US'));
    await db.add(_person('c', 'C', nat: 'US'));

    expect(await db.countByNat(), {'US': 2, 'GB': 1});
    expect(await db.averageAge(), 30);
  });

  test('cachePeople replaces the offline copy and keeps order', () async {
    await db.cachePeople([_person('a', 'A'), _person('b', 'B')]);
    await db.cachePeople([_person('c', 'C'), _person('d', 'D')]);

    expect((await db.cachedPeople()).map((p) => p.uuid), ['c', 'd']);
    expect(await db.count(), 0, reason: 'the cache is not the favourites');
  });
}
