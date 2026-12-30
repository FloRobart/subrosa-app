/// Merges a value which two sides may have changed since what they had in common, null
/// standing for a value which does not exist.
///
/// A value added, changed or removed on one side only is taken from that side. When
/// both sides changed it, [recent] wins, unless it is a removal: what the user typed on
/// the other side meanwhile is never dropped.
///
/// [commonValues] are the values that both sides had, the last one at the end. Each of
/// them is an old value, which the other side replaced; when the two sides have an old
/// value, the last one was replaced. Without any, nothing tells that a side removed the
/// value, which is kept.
///
/// SubRosa patch.
V? mergeThreeWays<V>({
  required List<V?> commonValues,
  required V? older,
  required V? recent,
}) {
  for (final commonValue in commonValues.reversed) {
    if (recent == commonValue) {
      return older;
    }
    if (older == commonValue) {
      return recent;
    }
  }

  return recent ?? older;
}
