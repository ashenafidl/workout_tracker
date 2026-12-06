import "package:material_ui/material_ui.dart";
import "package:phosphor_icons/phosphor_icons.dart";

/// Compact app-bar streak: fire icon and day count. Tapping opens the details.
class StreakCounter extends StatelessWidget {
  const new({
    super.key,
    required this.currentStreak,
    required this.isStreakCountedToday,
    required this.onTap,
  });

  final int currentStreak;
  final bool isStreakCountedToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final color = isStreakCountedToday
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;

    return Tooltip(
      message: "$currentStreak day streak",
      child: InkWell(
        onTap: onTap,
        borderRadius: .circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: .min,
            children: [
              PhosphorIcon(PhosphorIconsDuotone.fire, color: color),
              const SizedBox(width: 4),
              Text(
                "$currentStreak",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isStreakCountedToday
                      ? null
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
