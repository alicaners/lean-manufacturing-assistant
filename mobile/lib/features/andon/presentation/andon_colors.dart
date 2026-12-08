import 'package:flutter/material.dart';

/// Andon's own colours. The Material theme has no role for "hurry", and on
/// the shop floor amber means exactly that, so it is defined here.
abstract final class AndonColors {
  /// Background and text of a downtime that should be taken soon.
  static (Color background, Color foreground) warning(Brightness brightness) =>
      switch (brightness) {
        Brightness.dark => (const Color(0xFF5C4300), const Color(0xFFFFDEA6)),
        Brightness.light => (const Color(0xFFFFDEA6), const Color(0xFF261900)),
      };
}
