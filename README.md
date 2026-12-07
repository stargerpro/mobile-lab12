# People Book — Lab 12

Flutter app that fetches people from [randomuser.me](https://randomuser.me), remembers settings
with `shared_preferences` and keeps favourites in SQLite (`sqflite`).

- **People** — paged list (Load more), pull to refresh (new seed), Retry, offline cache.
- **Details** — everything about a person, star, note, POST to DummyJSON.
- **Favourites** — works offline; count, search, recent searches, stats, swipe to delete, notes.
- **Settings** — dark mode, page size (10/20/50), nationalities, reset.

```
lib/models   person.dart, people_page.dart
lib/data     people_api.dart, settings_store.dart, favourites_db.dart
lib/cubit    people_cubit.dart, settings_cubit.dart, favourites_cubit.dart
lib/screens  people, details, favourites, settings
```

Run the tests (no network or phone needed): `flutter test`.
Lab answers are in [NOTES.md](NOTES.md). Tags `p1-setup` … `p5-sqlite` mark each part.
