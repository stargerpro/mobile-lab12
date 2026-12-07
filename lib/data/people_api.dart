import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/people_page.dart';
import '../models/person.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PeopleApi {
  PeopleApi({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const _host = 'randomuser.me';
  static const _fields = 'name,location,email,login,dob,phone,id,picture,nat';

  Future<PeoplePage> getPeople({
    required String seed,
    int page = 1,
    int results = 20,
    List<String> nats = const [],
  }) async {
    final uri = Uri.https(_host, '/api/1.4/', {
      'seed': seed,
      'page': '$page',
      'results': '$results',
      'inc': _fields,
      if (nats.isNotEmpty) 'nat': nats.join(','),
    });
    final json = await _get(uri);
    try {
      return PeoplePage.fromJson(json);
    } on TypeError {
      throw const ApiException(
        'The server sent data the app does not understand.',
      );
    } on FormatException {
      throw const ApiException(
        'The server sent data the app does not understand.',
      );
    }
  }

  /// Stretch 4: randomuser.me is read-only, so send a favourite to DummyJSON.
  /// Returns the id the server says it created.
  Future<int> postToDummyJson(Person person) async {
    try {
      final response = await _client
          .post(
            Uri.https('dummyjson.com', '/users/add'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'firstName': person.firstName,
              'lastName': person.lastName,
              'email': person.email,
              'phone': person.phone,
              'age': person.age,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw ApiException(
          'Server answered ${response.statusCode}. Try again later.',
        );
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return json['id'] as int;
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to answer. Check your connection.',
      );
    } on http.ClientException {
      throw const ApiException('Could not reach the server. Are you online?');
    } on FormatException {
      throw const ApiException('The server sent a broken response.');
    } on TypeError {
      throw const ApiException(
        'The server sent data the app does not understand.',
      );
    }
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw ApiException(
          'Server answered ${response.statusCode}. Try again later.',
        );
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['error'] case final String message) {
        throw ApiException('The service has a problem: $message');
      }
      return json;
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to answer. Check your connection.',
      );
    } on http.ClientException {
      throw const ApiException('Could not reach the server. Are you online?');
    } on FormatException {
      throw const ApiException('The server sent a broken response.');
    }
  }
}
