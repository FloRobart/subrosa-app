/// Parses a `#RRGGBB` or `#AARRGGBB` color into its ARGB value, null when malformed.
int? parseHexColorValue(String hex) {
  final digits = hex.trim().replaceFirst('#', '');
  if (digits.length != 6 && digits.length != 8) {
    return null;
  }

  final value = int.tryParse(digits, radix: 16);
  if (value == null) {
    return null;
  }

  if (digits.length == 6) {
    return 0xFF000000 | value;
  }

  return value;
}
