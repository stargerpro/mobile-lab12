import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:people_book/cubit/favourites_cubit.dart';
import 'package:people_book/data/favourites_db.dart';
import 'package:people_book/models/person.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _amelia = Person(
  uuid: 'a',
  firstName: 'Amelia',
  lastName: 'Clarke',
  email: 'a@example.com',
  phone: '0',
  city: 'Leeds',
  country: 'United Kingdom',
  postcode: 'LS1',
  nat: 'GB',
  age: 30,
  thumbnail: 't',
  picture: 'p',
  birthday: DateTime.utc(1996),
  latitude: 0,
  longitude: 0,
);

void main() {
  sqfliteFfiInit();
  late FavouritesDb db;
  setUp(
    () async => db = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    ),
  );
  tearDown(() => db.close());

  blocTest<FavouritesCubit, FavouritesState>(
    'toggle adds, toggle again removes',
    build: () => FavouritesCubit(db),
    act: (cubit) async {
      await cubit.toggle(_amelia);
      await cubit.toggle(_amelia);
    },
    expect: () => [
      isA<FavouritesState>().having((s) => s.contains('a'), 'has a', isTrue),
      isA<FavouritesState>().having((s) => s.count, 'count', 0),
    ],
  );
}
