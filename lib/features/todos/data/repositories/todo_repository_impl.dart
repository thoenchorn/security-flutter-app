import 'dart:async';

import 'package:flutter_security_app/core/error/exceptions.dart';
import 'package:flutter_security_app/core/error/failure.dart';
import 'package:flutter_security_app/features/todos/data/datasources/todo_remote_data_source.dart';
import 'package:flutter_security_app/features/todos/domain/entities/todo.dart';
import 'package:flutter_security_app/features/todos/domain/repositories/todo_repository.dart';
import 'package:http/http.dart' as http;

class TodoRepositoryImpl implements TodoRepository {
  const TodoRepositoryImpl(this._remoteDataSource);

  final TodoRemoteDataSource _remoteDataSource;

  @override
  Future<List<Todo>> getTodos() {
    return _guard(_remoteDataSource.fetchTodos);
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ServerException catch (error) {
      throw Failure(error.message);
    } on TimeoutException {
      throw const Failure('The request timed out. Please try again.');
    } on http.ClientException {
      throw const Failure('Could not reach the server. Check your connection.');
    } on FormatException {
      throw const Failure('Received an invalid response from the server.');
    } catch (_) {
      throw const Failure('Something went wrong. Please try again.');
    }
  }
}
