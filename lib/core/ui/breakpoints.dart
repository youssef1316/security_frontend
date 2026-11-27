import 'package:flutter/widgets.dart';

/// Material 3 window classes (APP_FLOW section 12.1).
enum WindowSize {
  /// Below 600.
  compact,

  /// 600 to 839.
  medium,

  /// 840 to 1199.
  expanded,

  /// 1200 and above.
  large;

  static const double mediumFrom = 600;
  static const double expandedFrom = 840;
  static const double largeFrom = 1200;

  /// Pure: the window class for a width in logical pixels.
  static WindowSize fromWidth(double width) {
    if (width >= largeFrom) return WindowSize.large;
    if (width >= expandedFrom) return WindowSize.expanded;
    if (width >= mediumFrom) return WindowSize.medium;
    return WindowSize.compact;
  }

  /// The class of the current window. Only shared widgets call this; pages
  /// never read the screen size themselves.
  static WindowSize of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);
}

/// Widest page content (centred above this).
const double contentMaxWidth = 1200;

/// Widest form (one column).
const double formMaxWidth = 560;
