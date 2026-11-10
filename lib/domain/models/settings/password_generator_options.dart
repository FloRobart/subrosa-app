import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/config/constantes.dart';

part 'password_generator_options.freezed.dart';

/// Options of the random password generator.
@freezed
abstract class PasswordGeneratorOptions with _$PasswordGeneratorOptions {
  const factory PasswordGeneratorOptions({
    @Default(Constantes.defaultGeneratedPasswordLength) int length,
    @Default(true) bool useUppercase,
    @Default(true) bool useLowercase,
    @Default(true) bool useDigits,
    @Default(true) bool useSymbols,
  }) = _PasswordGeneratorOptions;
}
