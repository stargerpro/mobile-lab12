import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:people_book/data/people_api.dart';

void main() {
  test('a 200 response with an error key throws ApiException', () {
    final api = PeopleApi(
      client: MockClient((_) async => http.Response('{"error": "down"}', 200)),
    );
    expect(api.getPeople(seed: 'lab12'), throwsA(isA<ApiException>()));
  });

  test('a non-200 status throws ApiException', () {
    final api = PeopleApi(
      client: MockClient((_) async => http.Response('', 503)),
    );
    expect(api.getPeople(seed: 'lab12'), throwsA(isA<ApiException>()));
  });

  test('a ClientException becomes ApiException', () {
    final api = PeopleApi(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    expect(api.getPeople(seed: 'lab12'), throwsA(isA<ApiException>()));
  });

  test(
    'the fixture parses and the request carries seed, page and nat',
    () async {
      late Uri requested;
      final api = PeopleApi(
        client: MockClient((request) async {
          requested = request.url;
          return http.Response.bytes(
            File('test/fixtures/people.json').readAsBytesSync(),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final page = await api.getPeople(
        seed: 'lab12',
        page: 2,
        nats: ['us', 'gb'],
      );

      expect(page.people, hasLength(3));
      expect(requested.queryParameters['seed'], 'lab12');
      expect(requested.queryParameters['page'], '2');
      expect(requested.queryParameters['nat'], 'us,gb');
    },
  );
}
