import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_security_app/core/error/failure.dart';
import 'package:flutter_security_app/features/todos/domain/usecases/get_todos.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_event.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_filter.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_state.dart';

class TodoBloc extends Bloc<TodoEvent, TodoState> {
  TodoBloc({required this._getTodos}) : super(const TodoLoading()) {
    on<TodosFetched>(_onFetched, transformer: sequential());
    on<TodoFilterChanged>(_onFilterChanged, transformer: sequential());
  }

  final GetTodos _getTodos;

  Future<void> _onFetched(TodosFetched event, Emitter<TodoState> emit) async {
    final previous = state;
    final filter = previous is TodoLoaded ? previous.filter : TodoFilter.all;

    if (previous is! TodoLoaded && previous is! TodoLoading) {
      emit(const TodoLoading());
    }

    try {
      final todos = await _getTodos();
      emit(
        TodoLoaded(
          todos: todos,
          filter: filter,
          revision: previous is TodoLoaded ? previous.revision + 1 : 0,
        ),
      );
    } on Failure catch (failure) {
      if (previous is TodoLoaded) {
        emit(
          TodoLoaded(
            todos: previous.todos,
            filter: previous.filter,
            errorMessage: failure.message,
            revision: previous.revision + 1,
          ),
        );
      } else {
        emit(TodoError(failure.message));
      }
    }
  }

  void _onFilterChanged(TodoFilterChanged event, Emitter<TodoState> emit) {
    final current = state;
    if (current is! TodoLoaded || current.filter == event.filter) return;

    emit(
      TodoLoaded(
        todos: current.todos,
        filter: event.filter,
        revision: current.revision + 1,
      ),
    );
  }
}
