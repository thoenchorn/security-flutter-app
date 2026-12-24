import 'package:flutter_security_app/features/todos/domain/entities/todo.dart';
import 'package:flutter_security_app/features/todos/domain/repositories/todo_repository.dart';

/// Fetches all todos from the repository.
class GetTodos {
  const GetTodos(this._repository);

  final TodoRepository _repository;

  Future<List<Todo>> call() => _repository.getTodos();
}
