
import 'package:flutter/material.dart';


// ── Tree-shaking-safe icon pickers ──────────────────────────────────────
// Release builds' icon tree-shaker (ConstFinder) needs every icon to be
// traceable to a literal Icons.* constant. It does NOT reliably resolve a
// ternary written directly inside an Icon(...) call (`cond ? Icons.a :
// Icons.b`), nor indexed access into a list/map — both broke
// `flutter build apk --release` with "IconTreeShakerException: ConstFinder
// failure". A small function with a switch returning literal Icons.*
// constants per case is the pattern it DOES trace, so every
// conditionally-chosen icon in this file goes through one of these
// instead of an inline ternary.
IconData visibilityIcon(bool visible) {
  switch (visible) {
    case true: return Icons.visibility_off_outlined;
    default: return Icons.visibility_outlined;
  }
}

IconData alarmIcon(bool isSet) {
  switch (isSet) {
    case true: return Icons.alarm_on;
    default: return Icons.alarm_add;
  }
}

IconData reminderIcon(bool enabled) {
  switch (enabled) {
    case true: return Icons.notifications_active;
    default: return Icons.notifications_none;
  }
}

IconData favIcon(bool isFav) {
  switch (isFav) {
    case true: return Icons.star_rounded;
    default: return Icons.star_outline_rounded;
  }
}
