import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lean_assistant/core/l10n/l10n.dart';
import 'package:lean_assistant/core/push/push_notice.dart';

/// Shows a notification that arrives while the app is open, at the bottom
/// of whichever page is on screen. Android shows it only when the app is not.
class PushNoticeListener extends StatefulWidget {
  const PushNoticeListener({
    super.key,
    required this.notices,
    required this.child,
    this.openerFor,
  });

  final Stream<PushNotice> notices;
  final Widget child;

  /// What the "open" button does for a notice, or null for no button.
  final VoidCallback? Function(PushNotice notice)? openerFor;

  @override
  State<PushNoticeListener> createState() => _PushNoticeListenerState();
}

class _PushNoticeListenerState extends State<PushNoticeListener> {
  StreamSubscription<PushNotice>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.notices.listen(_show);
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _show(PushNotice notice) {
    if (!mounted) return;

    final open = widget.openerFor?.call(notice);

    ScaffoldMessenger.of(context)
      // A newer notification replaces the one on screen instead of queueing behind it.
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 8),
          action: open == null
              ? null
              : SnackBarAction(label: context.l10n.pushOpen, onPressed: open),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notice.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(notice.body),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
