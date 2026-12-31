import 'dart:math';
import 'dart:ui';

/// Contrast between two opaque colors as the WCAG measures it, from 1 (same luminance)
/// to 21 (black and white). A text needs at least 4.5, an icon or the border of a field 3.
double contrastRatio(Color first, Color second) {
  final firstLuminance = first.computeLuminance();
  final secondLuminance = second.computeLuminance();
  final lighter = max(firstLuminance, secondLuminance);
  final darker = min(firstLuminance, secondLuminance);

  return (lighter + 0.05) / (darker + 0.05);
}

/// White or black, whichever is easier to read on [background]. One of the two always
/// reaches the contrast that the WCAG asks for a text, whatever the background.
Color readableTextColorOn(Color background) {
  const white = Color(0xFFFFFFFF);
  const black = Color(0xFF000000);
  final whiteIsEasierToRead =
      contrastRatio(white, background) >= contrastRatio(black, background);

  return whiteIsEasierToRead ? white : black;
}
