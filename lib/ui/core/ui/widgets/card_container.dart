import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/themes/app_color_scheme.dart';

class CardContainer extends StatelessWidget {
  const CardContainer({
    super.key,
    required this.child,
    this.padding,
    this.accentColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// Color of a card that calls for the attention of the user: it tints the card and draws
  /// its border. The texts keep the color of the theme, which is easier to read.
  final Color? accentColor;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = accentColor;

    return Card(
      color: accent == null
          ? null
          : tintCard(theme.colorScheme.surfaceContainerLow, accent),
      shape: accent == null ? null : _borderedShape(theme, accent),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(16.0),
          child: child,
        ),
      ),
    );
  }

  /// The shape of the other cards, with a border in the color of [accent].
  ShapeBorder? _borderedShape(ThemeData theme, Color accent) {
    final themeShape = theme.cardTheme.shape;
    if (themeShape is! OutlinedBorder) {
      return themeShape;
    }

    return themeShape.copyWith(side: BorderSide(color: accent));
  }
}
