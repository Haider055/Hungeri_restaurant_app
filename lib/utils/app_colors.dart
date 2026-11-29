class MyColors {
  MyColors._();

  static const int primary = 0xFFFFB81C;
  static const int primaryLight = 0xFFFFCF5C; // gradients
  static const int primaryDeep = 0xFFE69A00; // gradients

  // Hungeri brand, taken from the logo
  static const int brandPurple = 0xFF2A1538;
  static const int brandRed = 0xFFE8412C;

  /// Text and icons on amber. White on amber is unreadable (1.7:1);
  /// purple is 9.6:1.
  static const int onPrimary = brandPurple;

  /// Amber for text on white: links, prices, tab labels (5.1:1).
  static const int primaryInk = 0xFF9A6200;
  static const int success = 0xFF34C759;
  static const int warning = 0xFFFF9500;
  static const int error = 0xFFFF3B30;
  static const int white = 0xFFFFFFFF;
  static const int base = brandPurple;
  static const int scaffold = 0xFFF2F2F7;
  static const int border = 0xFFE2E8F0;
  static const int textMid = 0xFFB7BEC9;
  static const int textMute = 0xFF747D8C;
  static const int surface = 0xFFFFFFFF;

  // Order status colors
  static const int pending = 0xFFFF9500;
  static const int accepted = 0xFF0B84FF;
  static const int preparing = 0xFF5856D6;
  static const int ready = 0xFF34C759;
  static const int dispatched = 0xFF30B0C7;
  static const int delivered = 0xFF34C759;
  static const int cancelled = 0xFFFF3B30;

  static const int grey100 = 0xFFF5F5F5;
  static const int grey300 = 0xFFE0E0E0;
  static const int grey500 = 0xFF9E9E9E;
  static const int grey600 = 0xFF757575;
  static const int black = 0xFF1A1A1A;
}
