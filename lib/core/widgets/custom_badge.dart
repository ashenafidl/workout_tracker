import "package:material_ui/material_ui.dart";
import "package:phosphor_icons/phosphor_icons.dart";

enum CustomBadgeTone { secondary, tertiary }

/// Small label used throughout the app. The icon is optional.
class CustomBadge extends StatelessWidget {
  const new({
    super.key,
    this.label,
    this.icon,
    this.tone = CustomBadgeTone.secondary,
  }) : assert(label != null || icon != null);

  final String? label;
  final IconData? icon;
  final CustomBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final background = switch (tone) {
      CustomBadgeTone.secondary => colorScheme.secondaryContainer,
      CustomBadgeTone.tertiary => colorScheme.tertiaryContainer,
    };
    final foreground = switch (tone) {
      CustomBadgeTone.secondary => colorScheme.onSecondaryContainer,
      CustomBadgeTone.tertiary => colorScheme.onTertiaryContainer,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: .circular(4)),
      child: Row(
        mainAxisSize: .min,
        children: [
          if (icon != null) PhosphorIcon(icon!, size: 14, color: foreground),
          if (icon != null && label != null) const SizedBox(width: 4),
          if (label != null)
            Text(
              label!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: foreground,
                fontSize: 10,
              ),
            ),
        ],
      ),
    );
  }
}
