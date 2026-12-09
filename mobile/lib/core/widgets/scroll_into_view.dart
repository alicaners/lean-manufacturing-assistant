import 'dart:async';

import 'package:flutter/widgets.dart';

/// Scrolls the list it is in until [child] is on screen, once, when it
/// first appears. For the one item a notification pointed at.
class ScrollIntoView extends StatefulWidget {
  const ScrollIntoView({super.key, required this.child});

  final Widget child;

  @override
  State<ScrollIntoView> createState() => _ScrollIntoViewState();
}

class _ScrollIntoViewState extends State<ScrollIntoView> {
  @override
  void initState() {
    super.initState();
    // After the first frame: only then does the list know where the child is.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 300),
          // A little below the top, so the item above still peeks in.
          alignment: 0.1,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
