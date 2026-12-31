import 'package:flutter/material.dart';

/// Look of the Material components, in the colors and the shape of a theme.
class ComponentThemes {
  const ComponentThemes({required this.colors, required this.borderRadius});

  final ColorScheme colors;
  final BorderRadius borderRadius;

  /// 48 high, the smallest target that a finger does not miss.
  static const Size _minimumButtonSize = Size(64, 48);

  static const EdgeInsets _buttonPadding = EdgeInsets.symmetric(
    vertical: 12,
    horizontal: 20,
  );

  RoundedRectangleBorder get _shape =>
      RoundedRectangleBorder(borderRadius: borderRadius);

  /// The border tells a surface from the one behind it, where a shadow would not show.
  RoundedRectangleBorder get _borderedShape => RoundedRectangleBorder(
    borderRadius: borderRadius,
    side: BorderSide(color: colors.outlineVariant),
  );

  /*==========*/
  /* SURFACES */
  /*==========*/
  /// The bar gets lighter once the content scrolls under it.
  AppBarTheme get appBar {
    final iconTheme = IconThemeData(color: colors.onSurface);

    return AppBarTheme(
      backgroundColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.scrolledUnder)
            ? colors.surfaceContainer
            : colors.surface,
      ),
      foregroundColor: colors.onSurface,
      iconTheme: iconTheme,
      actionsIconTheme: iconTheme,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    );
  }

  CardThemeData get card => CardThemeData(
    color: colors.surfaceContainerLow,
    elevation: 0,
    shape: _borderedShape,
    margin: EdgeInsets.zero,
  );

  DialogThemeData get dialog => DialogThemeData(shape: _borderedShape);

  PopupMenuThemeData get popupMenu => PopupMenuThemeData(
    shape: _borderedShape,
    iconColor: colors.onSurfaceVariant,
  );

  SnackBarThemeData get snackBar =>
      SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: _shape);

  /*=========*/
  /* BUTTONS */
  /*=========*/
  /// The main action of a screen, the only button in the primary color.
  ElevatedButtonThemeData get elevatedButton => ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
      minimumSize: _minimumButtonSize,
      padding: _buttonPadding,
      shape: _shape,
      elevation: 0,
    ),
  );

  /// The answer to a dialog or to a notice. Not in the primary color: a red one, as in
  /// the SubRosa themes, would make a harmless answer look like a deletion.
  FilledButtonThemeData get filledButton => FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: colors.secondary,
      foregroundColor: colors.onSecondary,
      minimumSize: _minimumButtonSize,
      padding: _buttonPadding,
      shape: _shape,
    ),
  );

  /// Neutral, so that it never competes with the main action.
  OutlinedButtonThemeData get outlinedButton => OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: colors.onSurface,
      side: BorderSide(color: colors.outline),
      minimumSize: _minimumButtonSize,
      padding: _buttonPadding,
      shape: _shape,
    ),
  );

  TextButtonThemeData get textButton => TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: colors.secondary,
      minimumSize: _minimumButtonSize,
      shape: _shape,
    ),
  );

  IconButtonThemeData get iconButton => IconButtonThemeData(
    style: IconButton.styleFrom(foregroundColor: colors.secondary),
  );

  FloatingActionButtonThemeData get floatingActionButton =>
      FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      );

  /*==========*/
  /* CONTROLS */
  /*==========*/
  InputDecorationTheme get inputDecoration => InputDecorationTheme(
    border: _fieldBorder(colors.outline),
    enabledBorder: _fieldBorder(colors.outline),
    focusedBorder: _fieldBorder(colors.secondary, width: 2),
    errorBorder: _fieldBorder(colors.error),
    focusedErrorBorder: _fieldBorder(colors.error, width: 2),
    /* Illustrates the field: only the icons that can be tapped have a color */
    prefixIconColor: colors.onSurfaceVariant,
    floatingLabelStyle: WidgetStateTextStyle.resolveWith(
      (states) => TextStyle(color: _fieldLabelColor(states)),
    ),
  );

  OutlineInputBorder _fieldBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Color _fieldLabelColor(Set<WidgetState> states) {
    if (states.contains(WidgetState.error)) {
      return colors.error;
    }
    if (states.contains(WidgetState.focused)) {
      return colors.secondary;
    }

    return colors.onSurfaceVariant;
  }

  TextSelectionThemeData get textSelection => TextSelectionThemeData(
    cursorColor: colors.secondary,
    selectionColor: colors.secondary.withValues(alpha: 0.35),
    selectionHandleColor: colors.secondary,
  );

  /// The null values keep the default color of a disabled switch.
  SwitchThemeData get switches => SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith(
      (states) => _isOn(states) ? colors.onSecondary : null,
    ),
    trackColor: WidgetStateProperty.resolveWith(
      (states) => _isOn(states) ? colors.secondary : null,
    ),
  );

  bool _isOn(Set<WidgetState> states) {
    return states.contains(WidgetState.selected) &&
        !states.contains(WidgetState.disabled);
  }

  SliderThemeData get slider => SliderThemeData(
    activeTrackColor: colors.secondary,
    inactiveTrackColor: colors.surfaceContainerHighest,
    thumbColor: colors.secondary,
    overlayColor: colors.secondary.withValues(alpha: 0.12),
  );

  ProgressIndicatorThemeData get progressIndicator =>
      ProgressIndicatorThemeData(color: colors.secondary);
}
