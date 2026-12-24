import 'package:equatable/equatable.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_filter.dart';

sealed class TodoEvent extends Equatable {
  const TodoEvent();

  @override
  List<Object?> get props => const [];
}

final class TodosFetched extends TodoEvent {
  const TodosFetched();
}

final class TodoFilterChanged extends TodoEvent {
  const TodoFilterChanged(this.filter);

  final TodoFilter filter;

  @override
  List<Object?> get props => [filter];
}
