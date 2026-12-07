import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/settings_store.dart';

class Settings {
  const Settings({
    required this.darkMode,
    required this.pageSize,
    required this.nationalities,
  });

  final bool darkMode;
  final int pageSize;
  final List<String> nationalities;

  Settings copyWith({
    bool? darkMode,
    int? pageSize,
    List<String>? nationalities,
  }) => Settings(
    darkMode: darkMode ?? this.darkMode,
    pageSize: pageSize ?? this.pageSize,
    nationalities: List.unmodifiable(nationalities ?? this.nationalities),
  );
}

class SettingsCubit extends Cubit<Settings> {
  SettingsCubit(this._store)
    : super(
        Settings(
          darkMode: _store.darkMode,
          pageSize: _store.pageSize,
          nationalities: List.unmodifiable(_store.nationalities),
        ),
      );

  final SettingsStore _store;

  static const pageSizes = [10, 20, 50];
  static const allNationalities = [
    'AU',
    'BR',
    'CA',
    'DE',
    'DK',
    'ES',
    'FR',
    'GB',
    'NL',
    'US',
  ];

  Future<void> setDarkMode(bool value) async {
    await _store.setDarkMode(value);
    emit(state.copyWith(darkMode: value));
  }

  Future<void> setPageSize(int value) async {
    await _store.setPageSize(value);
    emit(state.copyWith(pageSize: value));
  }

  Future<void> toggleNationality(String nat) async {
    final next = state.nationalities.contains(nat)
        ? state.nationalities.where((n) => n != nat).toList()
        : [...state.nationalities, nat];
    await _store.setNationalities(next);
    emit(state.copyWith(nationalities: next));
  }

  Future<void> reset() async {
    await _store.reset();
    emit(
      Settings(
        darkMode: _store.darkMode,
        pageSize: _store.pageSize,
        nationalities: List.unmodifiable(_store.nationalities),
      ),
    );
  }
}
