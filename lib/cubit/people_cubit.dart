import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/favourites_db.dart';
import '../data/people_api.dart';
import '../data/settings_store.dart';
import 'people_state.dart';

export 'people_state.dart';

class PeopleCubit extends Cubit<PeopleState> {
  PeopleCubit(this._api, this._settings, {this.cache})
    : super(const PeopleLoading());
  final PeopleApi _api;
  final SettingsStore _settings;

  /// Stretch 1: where the last successful page is kept for offline use.
  final FavouritesDb? cache;

  /// Loads page 1 with the stored seed, page size and nationalities.
  Future<void> load() async {
    emit(const PeopleLoading());
    try {
      final page = await _api.getPeople(
        seed: _settings.seed,
        results: _settings.pageSize,
        nats: _settings.nationalities,
      );
      if (isClosed) return;
      emit(PeopleLoaded(page.people, seed: page.seed, page: page.page));
      await cache?.cachePeople(page.people);
    } on ApiException catch (e) {
      final cached = await cache?.cachedPeople() ?? const [];
      if (isClosed) return;
      if (cached.isNotEmpty) {
        emit(
          PeopleLoaded(cached, seed: _settings.seed, page: 1, offline: true),
        );
      } else {
        emit(PeopleError(e.message));
      }
    }
  }

  /// Retry keeps the seed.
  Future<void> retry() => load();

  /// Refresh means new people: a new seed.
  Future<void> refresh() async {
    await _settings.setSeed(DateTime.now().millisecondsSinceEpoch.toString());
    await load();
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! PeopleLoaded || current.loadingMore) return;
    if (current.offline) return load();
    emit(
      PeopleLoaded(
        current.people,
        seed: current.seed,
        page: current.page,
        loadingMore: true,
      ),
    );
    try {
      final next = await _api.getPeople(
        seed: current.seed,
        page: current.page + 1,
        results: _settings.pageSize,
        nats: _settings.nationalities,
      );
      if (isClosed) return;
      emit(
        PeopleLoaded(
          [...current.people, ...next.people],
          seed: current.seed,
          page: next.page,
        ),
      );
    } on ApiException {
      if (!isClosed) {
        emit(
          PeopleLoaded(current.people, seed: current.seed, page: current.page),
        );
      }
    }
  }
}
