import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/favourites_db.dart';
import '../data/settings_store.dart';
import '../models/person.dart';

class FavouritesState {
  const FavouritesState({
    this.people = const [],
    this.byId = const {},
    this.count = 0,
    this.query = '',
    this.loading = true,
    this.byNat = const {},
    this.averageAge,
    this.recentSearches = const [],
  });

  /// The visible list (filtered by [query]), newest first.
  final List<Person> people;

  /// Every favourite by uuid, for the stars and the details screen.
  final Map<String, Person> byId;
  final int count;
  final String query;
  final bool loading;

  /// Favourites per nationality and average age, both computed by SQL.
  final Map<String, int> byNat;
  final double? averageAge;

  /// Last five searches from shared_preferences.
  final List<String> recentSearches;

  FavouritesState copyWith({
    List<Person>? people,
    Map<String, Person>? byId,
    int? count,
    String? query,
    bool? loading,
  }) => FavouritesState(
    people: people ?? this.people,
    byId: byId ?? this.byId,
    count: count ?? this.count,
    query: query ?? this.query,
    loading: loading ?? this.loading,
    byNat: byNat,
    averageAge: averageAge,
    recentSearches: recentSearches,
  );

  bool contains(String uuid) => byId.containsKey(uuid);
}

class FavouritesCubit extends Cubit<FavouritesState> {
  FavouritesCubit(this._db, [this._settings])
    : super(
        FavouritesState(recentSearches: _settings?.recentSearches ?? const []),
      );
  final FavouritesDb _db;
  final SettingsStore? _settings;

  Future<void> load() async {
    final all = await _db.all();
    final visible = state.query.isEmpty ? all : await _db.search(state.query);
    final count = await _db.count();
    if (isClosed) return;
    emit(
      FavouritesState(
        people: visible,
        byId: {for (final p in all) p.uuid: p},
        count: count,
        query: state.query,
        loading: false,
      ),
    );
  }

  Future<void> search(String query) async {
    emit(state.copyWith(query: query.trim(), loading: false));
    await load();
  }

  /// Search submitted: remember it in the recent searches.
  Future<void> submitSearch(String query) async {
    final settings = _settings;
    if (settings != null && query.trim().isNotEmpty) {
      final recent = await settings.addRecentSearch(query);
      if (isClosed) return;
      emit(
        FavouritesState(
          people: state.people,
          byId: state.byId,
          count: state.count,
          query: state.query,
          loading: state.loading,
          byNat: state.byNat,
          averageAge: state.averageAge,
          recentSearches: recent,
        ),
      );
    }
    await search(query);
  }

  Future<void> toggle(Person person) async {
    if (state.contains(person.uuid)) {
      await _db.remove(person.uuid);
    } else {
      await _db.add(person);
    }
    await load();
  }

  Future<void> remove(String uuid) async {
    // Drop it from the visible list at once (Dismissible needs that), then delete.
    emit(
      state.copyWith(
        people: state.people.where((p) => p.uuid != uuid).toList(),
        byId: {...state.byId}..remove(uuid),
        count: state.count - 1,
      ),
    );
    await _db.remove(uuid);
    await load();
  }

  Future<void> updateNote(String uuid, String? note) async {
    await _db.updateNote(uuid, note);
    await load();
  }
}
