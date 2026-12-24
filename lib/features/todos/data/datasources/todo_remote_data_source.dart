import 'dart:convert';

import 'package:flutter_security_app/core/error/exceptions.dart';
import 'package:flutter_security_app/features/todos/data/models/todo_model.dart';
import 'package:http/http.dart' as http;

abstract interface class TodoRemoteDataSource {
  Future<List<TodoModel>> fetchTodos();
}

class TodoRemoteDataSourceImpl implements TodoRemoteDataSource {
  TodoRemoteDataSourceImpl(this._client);

  final http.Client _client;

  static const _baseUrl = 'https://jsonplaceholder.typicode.com';
  static const _timeout = Duration(seconds: 10);

  @override
  Future<List<TodoModel>> fetchTodos() async {
    final response = await _client
        .get(Uri.parse('$_baseUrl/todos'))
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw ServerException(
        'Failed to load todos (status ${response.statusCode}).',
      );
    }

    final body = jsonDecode(response.body) as List<dynamic>;
    return body
        .map((item) => TodoModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
