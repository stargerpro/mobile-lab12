import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'cubit/favourites_cubit.dart';
import 'cubit/people_cubit.dart';
import 'cubit/settings_cubit.dart';
import 'data/favourites_db.dart';
import 'data/people_api.dart';
import 'data/settings_store.dart';
import 'screens/people_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // sqflite has no plugin for Linux/Windows desktop: use the FFI factory there.
  if (!kIsWeb && (Platform.isLinux || Platform.isWindows)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  final prefs = await SharedPreferences.getInstance();
  final favourites = await FavouritesDb.open();
  runApp(PeopleBookApp(settings: SettingsStore(prefs), favourites: favourites));
}

class PeopleBookApp extends StatelessWidget {
  const PeopleBookApp({
    super.key,
    required this.settings,
    required this.favourites,
  });

  final SettingsStore settings;
  final FavouritesDb favourites;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => PeopleApi()),
        RepositoryProvider.value(value: settings),
        RepositoryProvider.value(value: favourites),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SettingsCubit(settings)),
          BlocProvider(
            create: (_) => FavouritesCubit(favourites, settings)..load(),
          ),
          BlocProvider(
            create: (context) => PeopleCubit(
              context.read<PeopleApi>(),
              settings,
              cache: favourites,
            )..load(),
          ),
        ],
        child: BlocListener<SettingsCubit, Settings>(
          // Page size, nationalities or a reset change the list: reload it.
          listenWhen: (a, b) =>
              a.pageSize != b.pageSize ||
              !listEquals(a.nationalities, b.nationalities),
          listener: (context, _) => context.read<PeopleCubit>().load(),
          child: BlocBuilder<SettingsCubit, Settings>(
            buildWhen: (a, b) => a.darkMode != b.darkMode,
            builder: (context, s) => MaterialApp(
              title: 'People Book',
              theme: ThemeData(colorSchemeSeed: Colors.teal),
              darkTheme: ThemeData(
                colorSchemeSeed: Colors.teal,
                brightness: Brightness.dark,
              ),
              themeMode: s.darkMode ? ThemeMode.dark : ThemeMode.light,
              home: const PeopleScreen(),
            ),
          ),
        ),
      ),
    );
  }
}
