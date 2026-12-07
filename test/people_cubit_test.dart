import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:people_book/cubit/people_cubit.dart';
import 'package:people_book/data/people_api.dart';

PeopleApi _api() => PeopleApi(
      client: MockClient((_) async => http.Response.bytes(
            File('test/fixtures/people.json').readAsBytesSync(),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          )),
    );

void main() {
  blocTest<PeopleCubit, PeopleState>(
    'load emits loading then loaded',
    build: () => PeopleCubit(_api()),
    act: (cubit) => cubit.load(),
    expect: () => [isA<PeopleLoading>(), isA<PeopleLoaded>()],
  );

  blocTest<PeopleCubit, PeopleState>(
    'an API error emits PeopleError',
    build: () => PeopleCubit(PeopleApi(
        client: MockClient((_) async => http.Response('{"error":"down"}', 200)))),
    act: (cubit) => cubit.load(),
    expect: () => [isA<PeopleLoading>(), isA<PeopleError>()],
  );
}
