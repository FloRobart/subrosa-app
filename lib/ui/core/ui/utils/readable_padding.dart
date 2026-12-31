import 'dart:math';

import 'package:flutter/material.dart';

/// Beyond this width, the lines are too long to be read easily and the buttons too far
/// from what they act on.
const double _maximumContentWidth = 760;

/// The [padding] of the content of a screen, widened to center it in a wide window, like
/// on a computer or on a tablet.
///
/// To be given to the scroll view of the screen, not put around it: the margins then
/// belong to the scroll view, which also scrolls from there.
EdgeInsets readablePadding(BuildContext context, EdgeInsets padding) {
  final windowWidth = MediaQuery.sizeOf(context).width;
  final margin = max(0.0, (windowWidth - _maximumContentWidth) / 2);

  return padding + EdgeInsets.symmetric(horizontal: margin);
}
