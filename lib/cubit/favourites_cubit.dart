import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/favourites_db.dart';
import '../models/person.dart';

class FavouritesState {
  const FavouritesState({
    this.people = const [],
    this.byId = const {},
    this.count = 0,
    this.query = '',
    this.loading = true,
  });

  /// The visible list (filtered by [query]), newest first.
  final List<Person> people;

  /// Every favourite by uuid, for the stars and the details screen.
  final Map<String, Person> byId;
  final int count;
  final String query;
  final bool loading;

  bool contains(String uuid) => byId.containsKey(uuid);
}

class FavouritesCubit extends Cubit<FavouritesState> {
  FavouritesCubit(this._db) : super(const FavouritesState());
  final FavouritesDb _db;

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
    emit(
      FavouritesState(
        people: state.people,
        byId: state.byId,
        count: state.count,
        query: query.trim(),
        loading: false,
      ),
    );
    await load();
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
      FavouritesState(
        people: state.people.where((p) => p.uuid != uuid).toList(),
        byId: {...state.byId}..remove(uuid),
        count: state.count - 1,
        query: state.query,
        loading: false,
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
