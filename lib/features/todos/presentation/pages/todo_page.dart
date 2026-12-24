import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_security_app/core/security/security_cubit.dart';
import 'package:flutter_security_app/features/security/presentation/widgets/security_sheet.dart';
import 'package:flutter_security_app/features/todos/domain/entities/todo.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_bloc.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_event.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_filter.dart';
import 'package:flutter_security_app/features/todos/presentation/bloc/todo_state.dart';
import 'package:flutter_security_app/features/todos/presentation/widgets/todo_tile.dart';
import 'package:material_ui/material_ui.dart';

class TodoPage extends StatelessWidget {
  const TodoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<TodoBloc, TodoState>(
      listenWhen: (previous, current) =>
          current is TodoLoaded && current.errorMessage != null,
      listener: (context, state) {
        final message = (state as TodoLoaded).errorMessage;
        if (message == null) return;
        final colorScheme = Theme.of(context).colorScheme;

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: colorScheme.onInverseSurface,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(message)),
                ],
              ),
            ),
          );
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const _Header(),
              Expanded(
                child: BlocBuilder<TodoBloc, TodoState>(
                  builder: (context, state) {
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: switch (state) {
                        TodoLoading() => const _LoadingView(
                          key: ValueKey('loading'),
                        ),
                        TodoError(:final message) => _ErrorView(
                          key: const ValueKey('error'),
                          message: message,
                        ),
                        TodoLoaded() => _LoadedView(
                          key: const ValueKey('loaded'),
                          state: state,
                        ),
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Tasks',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "${_greeting()}, let's get things done",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          BlocBuilder<SecurityCubit, SecurityState>(
            builder: (context, state) {
              final enabled = state.isProtected;
              final colorScheme = Theme.of(context).colorScheme;

              return IconButton.filledTonal(
                tooltip: 'Privacy & security',
                onPressed: () => showSecuritySheet(context),
                style: enabled
                    ? null
                    : IconButton.styleFrom(
                        backgroundColor: colorScheme.errorContainer,
                        foregroundColor: colorScheme.onErrorContainer,
                      ),
                icon: Icon(
                  enabled ? Icons.shield_rounded : Icons.shield_outlined,
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'Refresh',
            onPressed: () => context.read<TodoBloc>().add(const TodosFetched()),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }
}

class _LoadedView extends StatelessWidget {
  const _LoadedView({super.key, required this.state});

  final TodoLoaded state;

  @override
  Widget build(BuildContext context) {
    final todos = state.visibleTodos;

    return Column(
      children: [
        _ProgressCard(todos: state.todos),
        const SizedBox(height: 16),
        _FilterBar(filter: state.filter, todos: state.todos),
        const SizedBox(height: 10),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _refresh(context),
            color: Theme.of(context).colorScheme.primary,
            child: todos.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 40),
                      _EmptyView(filter: state.filter),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: todos.length,
                    itemBuilder: (context, index) {
                      final todo = todos[index];
                      return TodoTile(key: ValueKey(todo.id), todo: todo);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _refresh(BuildContext context) {
    final bloc = context.read<TodoBloc>();
    final refreshed = bloc.stream.firstWhere(
      (state) => state is TodoLoaded || state is TodoError,
    );
    bloc.add(const TodosFetched());
    return refreshed.then((_) {});
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.todos});

  final List<Todo> todos;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = todos.length;
    final completed = todos.where((todo) => todo.completed).length;
    final progress = total == 0 ? 0.0 : completed / total;
    final percent = (progress * 100).round();
    final taskLabel = total == 1 ? 'task' : 'tasks';

    final (title, subtitle, icon) = total == 0
        ? (
            "Let's plan your day",
            'Add your first task to get started',
            Icons.wb_sunny_rounded,
          )
        : completed == total
        ? (
            'All done!',
            'You completed all $total $taskLabel',
            Icons.emoji_events_rounded,
          )
        : (
            'Keep it up!',
            '$completed of $total $taskLabel completed',
            Icons.local_fire_department_rounded,
          );

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 8,
                backgroundColor: Colors.white.withValues(alpha: 0.22),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$percent% complete',
            style: theme.textTheme.labelMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.filter, required this.todos});

  final TodoFilter filter;
  final List<Todo> todos;

  @override
  Widget build(BuildContext context) {
    final completedCount = todos.where((todo) => todo.completed).length;
    final pendingCount = todos.length - completedCount;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _FilterTab(
            label: 'All',
            count: todos.length,
            selected: filter == TodoFilter.all,
            onTap: () => context.read<TodoBloc>().add(
              const TodoFilterChanged(TodoFilter.all),
            ),
          ),
          _FilterTab(
            label: 'To do',
            count: pendingCount,
            selected: filter == TodoFilter.pending,
            onTap: () => context.read<TodoBloc>().add(
              const TodoFilterChanged(TodoFilter.pending),
            ),
          ),
          _FilterTab(
            label: 'Done',
            count: completedCount,
            selected: filter == TodoFilter.completed,
            onTap: () => context.read<TodoBloc>().add(
              const TodoFilterChanged(TodoFilter.completed),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? colorScheme.surfaceContainerLowest : null,
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? colorScheme.primary.withValues(alpha: 0.12)
                        : colorScheme.onSurface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Loading your tasks...',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.filter});

  final TodoFilter filter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final (icon, title, subtitle) = switch (filter) {
      TodoFilter.all => (
        Icons.checklist_rounded,
        'No tasks found',
        'Pull to refresh to check again.',
      ),
      TodoFilter.pending => (
        Icons.done_all_rounded,
        'All caught up!',
        'Nothing pending. Enjoy the free time.',
      ),
      TodoFilter.completed => (
        Icons.flag_rounded,
        'Nothing completed yet',
        'Check off a task and it will show up here.',
      ),
    };

    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colorScheme.primary.withValues(alpha: 0.1),
          ),
          child: Icon(icon, size: 44, color: colorScheme.primary),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.errorContainer,
              ),
              child: Icon(
                Icons.cloud_off_rounded,
                size: 44,
                color: colorScheme.onErrorContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Oops, something went wrong',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () =>
                  context.read<TodoBloc>().add(const TodosFetched()),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
