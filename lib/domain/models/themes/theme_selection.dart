import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'theme_selection.freezed.dart';

/// The themes chosen by the user: one light theme, one dark theme, and when to use each.
@freezed
abstract class ThemeSelection with _$ThemeSelection {
  const factory ThemeSelection({
    @Default(ThemeMode.system) ThemeMode mode,
    @Default('subrosa_light') String lightThemeId,
    @Default('subrosa_dark') String darkThemeId,
  }) = _ThemeSelection;
}
