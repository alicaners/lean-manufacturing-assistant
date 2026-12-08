import 'package:flutter/material.dart';

/// The big button of the Andon screens: an icon over a short label,
/// large enough to press with a work glove. Filled when [selected].
class AndonButton extends StatelessWidget {
  const AndonButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  /// Twice the 48 dp a touch target needs at least.
  static const double minHeight = 96;

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(minHeight),
      padding: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 36),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ],
    );

    return Semantics(
      selected: selected,
      child: selected
          ? FilledButton(onPressed: onPressed, style: style, child: content)
          : FilledButton.tonal(
              onPressed: onPressed,
              style: style,
              child: content,
            ),
    );
  }
}
