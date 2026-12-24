import 'package:equatable/equatable.dart';
import 'package:flutter_security_app/features/todos/domain/entities/todo.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_filter.dart';

sealed class TodoState extends Equatable {
  const TodoState();

  @override
  List<Object?> get props => const [];
}

final class TodoLoading extends TodoState {
  const TodoLoading();
}

final class TodoError extends TodoState {
  const TodoError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class TodoLoaded extends TodoState {
  const TodoLoaded({
    required this.todos,
    this.filter = TodoFilter.all,
    this.errorMessage,
    this.revision = 0,
  });

  final List<Todo> todos;
  final TodoFilter filter;

  /// Transient error from an add/toggle/delete action, surfaced as a snackbar.
  final String? errorMessage;

  /// Bumped on every emission so identical payloads still notify listeners.
  final int revision;

  List<Todo> get visibleTodos => switch (filter) {
    TodoFilter.all => todos,
    TodoFilter.pending => todos.where((todo) => !todo.completed).toList(),
    TodoFilter.completed => todos.where((todo) => todo.completed).toList(),
  };

  @override
  List<Object?> get props => [todos, filter, errorMessage, revision];
}
