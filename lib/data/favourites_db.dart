import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/person.dart';

class FavouritesDb {
  FavouritesDb(this._db);
  final Database _db;

  static const _table = 'favourites';
  static const _cache = 'cached_people';
  static const version = 3;

  static const _createFavourites =
      '''
    CREATE TABLE $_table (
      uuid       TEXT PRIMARY KEY,
      first_name TEXT NOT NULL,
      last_name  TEXT NOT NULL,
      email      TEXT NOT NULL,
      phone      TEXT NOT NULL,
      city       TEXT NOT NULL,
      country    TEXT NOT NULL,
      postcode   TEXT NOT NULL,
      nat        TEXT NOT NULL,
      age        INTEGER NOT NULL,
      thumbnail  TEXT NOT NULL,
      picture    TEXT NOT NULL,
      birthday   TEXT NOT NULL,
      latitude   REAL NOT NULL,
      longitude  REAL NOT NULL,
      id_value   TEXT,
      saved_at   INTEGER NOT NULL,
      note       TEXT
    )''';

  // Same columns as a person row, plus its position in the cached page.
  static const _createCache =
      '''
    CREATE TABLE $_cache (
      uuid       TEXT PRIMARY KEY,
      position   INTEGER NOT NULL,
      first_name TEXT NOT NULL,
      last_name  TEXT NOT NULL,
      email      TEXT NOT NULL,
      phone      TEXT NOT NULL,
      city       TEXT NOT NULL,
      country    TEXT NOT NULL,
      postcode   TEXT NOT NULL,
      nat        TEXT NOT NULL,
      age        INTEGER NOT NULL,
      thumbnail  TEXT NOT NULL,
      picture    TEXT NOT NULL,
      birthday   TEXT NOT NULL,
      latitude   REAL NOT NULL,
      longitude  REAL NOT NULL,
      id_value   TEXT,
      note       TEXT
    )''';

  static Future<FavouritesDb> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final db = await f.openDatabase(
      path ?? join(await f.getDatabasesPath(), 'people_book.db'),
      options: OpenDatabaseOptions(
        version: version,
        // New install: the newest schema in one go.
        onCreate: (db, version) async {
          await db.execute(_createFavourites);
          await db.execute(_createCache);
        },
        // Existing install: walk every step from the old version.
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE $_table ADD COLUMN note TEXT');
          }
          if (oldVersion < 3) {
            await db.execute(_createCache);
          }
        },
      ),
    );
    return FavouritesDb(db);
  }

  Future<void> add(Person person, {DateTime? savedAt}) => _db.insert(_table, {
    ...person.toMap(),
    'saved_at': (savedAt ?? DateTime.now()).millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<List<Person>> all() async {
    final rows = await _db.query(_table, orderBy: 'saved_at DESC');
    return rows.map(Person.fromMap).toList();
  }

  Future<List<Person>> search(String text) async {
    final pattern = '%${text.trim()}%';
    final rows = await _db.query(
      _table,
      where: 'first_name LIKE ? OR last_name LIKE ?',
      whereArgs: [pattern, pattern],
      orderBy: 'saved_at DESC',
    );
    return rows.map(Person.fromMap).toList();
  }

  Future<bool> isFavourite(String uuid) async {
    final rows = await _db.query(
      _table,
      columns: ['uuid'],
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> count() async =>
      Sqflite.firstIntValue(
        await _db.rawQuery('SELECT COUNT(*) FROM $_table'),
      ) ??
      0;

  Future<void> updateNote(String uuid, String? note) => _db.update(
    _table,
    {'note': (note == null || note.trim().isEmpty) ? null : note.trim()},
    where: 'uuid = ?',
    whereArgs: [uuid],
  );

  Future<void> remove(String uuid) =>
      _db.delete(_table, where: 'uuid = ?', whereArgs: [uuid]);

  // ---- Stretch 1: offline copy of the last successful page ----

  /// Replaces the cache with [people] in one transaction, one batch.
  Future<void> cachePeople(List<Person> people) => _db.transaction((txn) async {
    final batch = txn.batch();
    batch.delete(_cache);
    for (var i = 0; i < people.length; i++) {
      batch.insert(_cache, {
        ...people[i].toMap(),
        'position': i,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  });

  Future<List<Person>> cachedPeople() async {
    final rows = await _db.query(_cache, orderBy: 'position');
    return rows.map(Person.fromMap).toList();
  }

  // ---- Stretch 2: statistics computed by SQL ----

  Future<Map<String, int>> countByNat() async {
    final rows = await _db.rawQuery(
      'SELECT nat, COUNT(*) AS n FROM $_table GROUP BY nat ORDER BY n DESC, nat',
    );
    return {for (final r in rows) r['nat'] as String: r['n'] as int};
  }

  Future<double?> averageAge() async {
    final rows = await _db.rawQuery('SELECT AVG(age) AS avg FROM $_table');
    return (rows.first['avg'] as num?)?.toDouble();
  }

  Future<void> close() => _db.close();
}
