import 'package:flutter/material.dart';

/// Backgrounds of the avatars without an icon. They all have the same luminance: no
/// account draws more attention than another, a white letter can be read on each of them,
/// and each of them stands out on the cards of the light and dark themes.
const List<Color> avatarColors = [
  Color(0xFF246BCF),
  Color(0xFFB64E1A),
  Color(0xFF177984),
  Color(0xFF8057C7),
  Color(0xFF297C4C),
  Color(0xFFB73D93),
  Color(0xFF8E670C),
  Color(0xFF5E6F87),
];

/// The color of the avatar of [title], always the same: the user learns to find an
/// account by its color. Not based on `hashCode`, which nothing guarantees from one
/// launch or platform to the next. The position of each letter counts, which spreads the
/// accounts more evenly over the colors.
Color avatarColorOf(String title) {
  final codeUnits = title.toLowerCase().codeUnits;
  var checksum = 0;
  for (var index = 0; index < codeUnits.length; index++) {
    checksum += (index + 1) * codeUnits[index];
  }

  return avatarColors[checksum % avatarColors.length];
}
