import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:people_book/models/people_page.dart';
import 'package:people_book/models/person.dart';

Map<String, dynamic> _person({Object? postcode = 12345, Object? idValue}) => {
      'name': {'title': 'Mr', 'first': 'Test', 'last': 'Person'},
      'location': {
        'city': 'Leeds',
        'country': 'United Kingdom',
        'postcode': postcode,
        'coordinates': {'latitude': '-69.8246', 'longitude': '12.5'},
      },
      'email': 'test@example.com',
      'login': {'uuid': 'abc-123'},
      'dob': {'date': '1990-05-01T10:00:00.000Z', 'age': 36},
      'phone': '0123',
      'id': {'name': '', 'value': idValue},
      'picture': {'large': 'l.jpg', 'medium': 'm.jpg', 'thumbnail': 't.jpg'},
      'nat': 'GB',
    };

void main() {
  test('fixture parses into three people with String postcode and double coordinates', () {
    final raw = File('test/fixtures/people.json').readAsStringSync();
    final page = PeoplePage.fromJson(jsonDecode(raw) as Map<String, dynamic>);

    expect(page.people, hasLength(3));
    expect(page.seed, 'lab12');
    expect(page.page, 1);
    for (final p in page.people) {
      expect(p.postcode, isA<String>());
      expect(p.latitude, isA<double>());
      expect(p.longitude, isA<double>());
    }
    expect(page.people.first.fullName, 'Douglas Cruz');
    expect(page.people.first.latitude, 87.3217);
  });

  test('int postcode and null id value do not crash', () {
    final person = Person.fromJson(_person(postcode: 12345, idValue: null));

    expect(person.postcode, '12345');
    expect(person.idValue, isNull);
    expect(person.latitude, -69.8246);
    expect(person.birthday.year, 1990);
  });

  test('String postcode is kept as is', () {
    final person = Person.fromJson(_person(postcode: 'K8 0QN', idValue: 'X1'));
    expect(person.postcode, 'K8 0QN');
    expect(person.idValue, 'X1');
  });
}
