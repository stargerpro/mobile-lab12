# Lab 12 — People Book: notes

## Part 1 · Setup and first request

**Run `peek.dart` twice, then without `seed`.**
With `seed=lab12` both runs print the same three people (Douglas, Ibralina, ایلیا).
Without the seed every run gives three different people (e.g. Vitaliano/Léonie/Anđela, then
Emma/Karolina/Jaime). The seed is what makes the result set *stable*: page 2 only "follows"
page 1 if both come from the same seed, and a test can only assert on names if the data is
repeatable.

**Nested two levels deep, number sent as string, unique id.**
- Two levels deep: `location.street.name`, `location.coordinates.latitude`, `location.timezone.offset`.
- Number sent as a string: `location.coordinates.latitude` / `longitude` (`"87.3217"`).
- Unique id: `login.uuid` (e.g. `42f5dc11-3943-49d6-8f79-581949b5c22f`).

**`results=20&nat=us,gb,nl` — runtimeType of every postcode.**
US postcodes arrive as `int`, GB and NL postcodes as `String`.
So the same field has two types depending on the country.

**`gender=female` together with a seed.**
With `seed=lab12` the filter is *not* respected: the response still contains men
(Douglas, Antonino, …). The seed wins and fixes the whole result set, filters included.

**`info` has no `total`.**
There is no end to the data — the generator can always make another page. A *Load more*
button therefore never knows when it is "done"; it just asks for `page + 1` and we show how
many people are loaded so far instead of "x of y".

## Part 2 · Models and API

**`coordinates.latitude` arrives as `"-69.8246"`. What happens with `as double`?**
`as double` throws a `TypeError` (`String is not a subtype of double`) at runtime. The right
call is `double.parse(value.toString())` (we use `double.tryParse(...) ?? 0`), which also
accepts the case where some version sends a real number.

**Why is ignoring keys you do not need the right default?**
The JSON also contains `login.password`, `salt`, `md5`, `sha1`, `sha256`. Reading only what the
model needs keeps the model small, means new or removed extra fields never break parsing, and
avoids carrying sensitive data (passwords/hashes) through the app or into the database.
Also `inc=` asks the server not to send most of them in the first place.

## Part 3 · Cubit

**Retry keeps the seed and pull to refresh changes it. Why?**
Retry means "the last request failed, try the same thing again" — the user expects the
same list they were about to see, so the seed stays. Pull to refresh means "give me something
new" — with the same seed the API would return exactly the same people, so refresh has to
make a new seed.

**Lab 11 needed a second request for details, this lab does not. Why?**
In Lab 11 the list endpoint returned only a summary and the detail endpoint (`/users/{id}`)
returned the full object. randomuser.me returns every field for every person in the list
response, and it has no "get one person by id" endpoint at all — so we pass the whole
`Person` to the details screen.

## Part 4 · shared_preferences

**Belongs in shared_preferences or not?**
- *The theme* — yes: one small `bool`, read once at start-up.
- *A login token* — no: shared_preferences is plain unencrypted XML/plist; secrets belong in
  secure storage (Keystore/Keychain, e.g. `flutter_secure_storage`).
- *500 favourite people* — no: structured records you want to search, sort and count; that is
  a database job (SQLite), and the whole prefs file is loaded into memory at start-up.
- *The last seed* — yes: one short `String` that must survive a restart.

**Misspell the key in one getter only.**
The compiler says nothing — keys are just strings. The getter reads a key nobody writes, gets
`null`, and falls back to the default, so the user changes a setting, it seems to save, but
after a restart it is back to the default. That is why keys are `static const` constants.

**Where are the values stored (Device Explorer)?**
`/data/data/com.example.people_book/shared_prefs/FlutterSharedPreferences.xml`.
It is an XML file; every key is prefixed with `flutter.`, e.g.
`<boolean name="flutter.dark_mode" value="true" />`,
`<long name="flutter.page_size" value="50" />`,
`<string name="flutter.seed">lab12</string>`; the `List<String>` is stored as an encoded string.

**Uninstall and reinstall.**
All settings are gone — the prefs file lives in the app's private data directory, which is
deleted on uninstall (unless Android Auto Backup restores it).

## Part 5 · SQLite

**`search` with interpolation and `O'Brien`.**
`WHERE first_name LIKE '%O'Brien%'` — the `'` ends the string literal early, the SQL is
invalid and sqflite throws a `DatabaseException` (syntax error). Worse, a crafted search text
can change the query (SQL injection). With `whereArgs` the value is bound as a parameter:
the database treats it purely as data, quotes and all, and the search simply works.

**After T16, `no such column` on a phone that already had the database. Why? Two fixes.**
`onCreate` only runs when the database file does not exist. The old file still has the
version-1 table without the new columns, so the insert fails.
1. Uninstall the app / delete the database file — fine on your dev phone, unacceptable for
   real users because it wipes all their favourites.
2. Raise `version` and add an `onUpgrade` that runs `ALTER TABLE ... ADD COLUMN` — the right
   fix for an installed app: existing rows are kept.

**Why store the whole person and not only the uuid?**
The API cannot return a person by id, and without a seed you would never see that person
again. The favourites screen also must work offline. So the row must contain everything the
screen shows.

**`SELECT nat, COUNT(*) FROM favourites GROUP BY nat`** (App Inspection, after starring a few):

> TODO: run this in Android Studio → App Inspection → Database Inspector on your phone and
> paste the result table here. (The app runs the same query for the statistics stretch goal.)

**T16 — birthday type.** Stored as `TEXT` in ISO-8601 UTC (`1996-03-14T00:00:00.000Z`).
SQLite has no `DateTime`; ISO text is readable in the Database Inspector and sorts in date
order as plain text. `latitude`/`longitude` are `REAL`, `id_value` and `note` are nullable `TEXT`.

**T19 — migrations.** Version 1 created `favourites`; version 2 adds `note` via
`ALTER TABLE favourites ADD COLUMN note TEXT` in `onUpgrade` (the column is also in `onCreate`
for new installs). The stretch goal "offline copy" added a second table, so the database is now
at **version 3**: `onUpgrade` walks each step (`if (oldVersion < 2) …`, `if (oldVersion < 3) …`),
so a phone on version 1 gets both changes and keeps its rows. The test
`a version 1 database upgrades …` in `test/favourites_db_test.dart` proves this.

## Stretch goals

1. **Offline copy of the list** — every successful page 1 is written to `cached_people` with one
   `batch` inside a `transaction` (`FavouritesDb.cachePeople`). When the request fails the
   Cubit emits the cached people with `offline: true` and the list shows an *Offline* banner.
2. **Statistics** — `SELECT nat, COUNT(*) … GROUP BY nat` and `SELECT AVG(age) …` in
   `FavouritesDb`, shown above the favourites list.
3. **Recent searches** — `SettingsStore.recentSearches` (`List<String>`, newest first, no
   duplicates, max 5). Saved when a search is submitted; tap a chip to search again.
4. **POST request** — *Send to DummyJSON (POST)* on a favourite's details screen sends it to
   `https://dummyjson.com/users/add` and shows the returned id.
   That person cannot be fetched afterwards because DummyJSON only *simulates* writes: it answers
   with a new id but never stores anything, so `GET /users/{id}` for that id returns 404.

## Checkpoint questions

**1. Trace one person from HTTP to a favourites row and back after a restart offline.**
1. `PeopleApi._get` (`lib/data/people_api.dart`): `http.Response.body` is a `String`,
   `jsonDecode` turns it into a `Map<String, dynamic>`.
2. `PeoplePage.fromJson` (`lib/models/people_page.dart`) takes `results` as a `List` and calls
   `Person.fromJson` (`lib/models/person.dart`) on each `Map` → `Person`.
3. `PeopleCubit` (`lib/cubit/people_cubit.dart`) emits `PeopleLoaded(List<Person>)`; the
   `PeoplePage`/`PersonTile` widgets draw it.
4. Star tapped → `FavouritesCubit.toggle(person)` → `FavouritesDb.add` (`lib/data/favourites_db.dart`):
   `person.toMap()` → `Map<String, Object?>` → one row in table `favourites` in `people_book.db`.
5. After a restart without network: `main.dart` opens the database, `FavouritesCubit.load()`
   calls `FavouritesDb.all()` → `List<Map<String, Object?>>` rows → `Person.fromMap` → `Person`
   → `FavouritesState` → `FavouritesScreen` draws it (`lib/screens/favourites_screen.dart`).

**2. Three places for data.**
- *Network (randomuser.me)*: fresh people for the list. It does not belong in prefs or SQLite
  because it is endless, generated data — we only keep what the user chooses.
- *shared_preferences*: theme, page size, nationalities, seed. Small single values read at
  start-up; a table would be overkill and the network cannot store anything.
- *SQLite*: favourites (and the offline cache). Many structured rows that are searched, sorted
  and counted; prefs has no queries and the API is read-only.

**3. What do `seed` and `page` do together, and why save the seed?**
The seed picks one fixed, endless, ordered list of generated people; `page` (with `results`)
picks a slice of it. Same seed + page 2 = always the same second page. We save the seed so
that after a restart the app shows the same people again and Load more still continues
the same list.

**4. When does `onCreate` run, when `onUpgrade`? What does reinstall lose?**
`onCreate` runs once, when the database file does not exist yet (new install). `onUpgrade` runs
when the file exists but its stored `user_version` is lower than the `version` passed to
`openDatabase`. "Fix it by reinstalling" deletes the database file, so the user loses every
favourite and note they saved.

**5. Why `?` for every value, and why constant preference keys?**
- `?` arguments: values are bound as data, never parsed as SQL. Prevents broken queries on
  quotes (`O'Brien`) and SQL injection.
- Constant keys: a key is only a string, a typo is not a compile error. One constant used by
  both getter and setter prevents the "setting saves but is gone after restart" bug where the
  getter reads a different key than the setter writes.
