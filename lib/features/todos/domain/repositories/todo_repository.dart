import 'package:flutter_security_app/features/todos/domain/entities/todo.dart';

abstract interface class TodoRepository {
  Future<List<Todo>> getTodos();
}
