import 'package:flutter_security_app/features/todos/domain/entities/todo.dart';
import 'package:material_ui/material_ui.dart';

class TodoTile extends StatelessWidget {
  const TodoTile({super.key, required this.todo});

  final Todo todo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: Material(
        color: colorScheme.surfaceContainerLowest,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        elevation: isLight ? 1.5 : 0,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              _StatusIndicator(completed: todo.completed),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  todo.title,
                  style: (theme.textTheme.bodyLarge ?? const TextStyle())
                      .copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: todo.completed
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.onSurface,
                        decoration: todo.completed
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        decorationColor: colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: completed ? colorScheme.primary : Colors.transparent,
        border: Border.all(
          color: completed ? colorScheme.primary : colorScheme.outlineVariant,
          width: 2,
        ),
        boxShadow: completed
            ? [
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: completed
          ? Icon(Icons.check_rounded, size: 16, color: colorScheme.onPrimary)
          : null,
    );
  }
}
