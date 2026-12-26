part of '../main.dart';

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      borderRadius: BorderRadius.circular(99),
      color: scheme.surfaceContainerHighest,
      child: Text(
        label,
        style: theme.textTheme.labelSmall.copyWith(
          fontSize: 9.8,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
