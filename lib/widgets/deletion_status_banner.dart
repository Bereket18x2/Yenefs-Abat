import 'dart:async';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

/// Shown on the sign-in screen after an account deletion was accepted.
/// Polls `deletionReceipts/{receiptId}` from the server with exponential
/// backoff while visible. The receipt is discarded only once the server
/// reports `complete`; offline / missing / expired stay "not yet confirmed".
class DeletionStatusBanner extends StatefulWidget {
  final bool isDark;
  const DeletionStatusBanner({super.key, required this.isDark});
  @override
  State<DeletionStatusBanner> createState() => _DeletionStatusBannerState();
}

class _DeletionStatusBannerState extends State<DeletionStatusBanner> {
  PendingErasure? _pending;
  ReceiptStatus? _status;
  bool _confirmed = false;
  Timer? _timer;
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final p = await AccountDeletionService.pending();
    if (!mounted || p == null) return;
    setState(() => _pending = p);
    await _check();
  }

  Future<void> _check() async {
    if (_pending == null) return;
    // reconcile(): looks up reserved and accepted receipts on the server,
    // runs (or retries) local cleanup, and discards a completed receipt.
    final status = await AccountDeletionService.reconcile();
    if (!mounted) return;
    final now = await AccountDeletionService.pending();
    if (!mounted) return;
    if (status == ReceiptStatus.complete && now == null) {
      setState(() { _status = status; _confirmed = true; _pending = null; });
      return;
    }
    setState(() { _status = status; _pending = now ?? _pending; });
    // 5s, 10s, 20s … capped at 5 minutes.
    final delay = Duration(seconds: (5 * (1 << _attempt.clamp(0, 6))).clamp(5, 300));
    _attempt++;
    _timer = Timer(delay, _check);
  }

  Future<void> _dismiss() async {
    final ok = await showConfirmDialog(context,
      isDark: widget.isDark,
      title: 'Stop tracking this deletion?',
      message: 'Deletion continues on our servers, but this phone will no longer be able to check its status.',
      confirmLabel: 'Stop tracking',
    );
    if (!ok) return;
    _timer?.cancel();
    await AccountDeletionService.discard();
    if (mounted) setState(() => _pending = null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_pending == null && !_confirmed) return const SizedBox.shrink();
    final c = AppColors(widget.isDark);
    final (title, body) = _confirmed
        ? ('Your account has been deleted', 'Thank you for using Yenefs Abat. መለያዎ ተሰርዟል።')
        : _status == ReceiptStatus.pending || _status == ReceiptStatus.complete
            ? ('Account deletion in progress', 'Our servers are removing your data. This can take a little while.')
            : ('Deletion not yet confirmed', "We couldn't confirm a deletion request from this phone yet (you may be offline). We'll keep checking while this screen is open.");
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SectionCard(
        isDark: widget.isDark,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(_confirmed ? Icons.check_circle_outline : Icons.hourglass_top_rounded, color: _confirmed ? c.teal : c.goldText),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(color: c.text, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(body, style: TextStyle(color: c.muted, fontSize: 12.5, height: 1.4)),
          ])),
          if (!_confirmed) IconButton(tooltip: 'Stop tracking', onPressed: _dismiss, icon: Icon(Icons.close, color: c.muted, size: 18)),
        ]),
      ),
    );
  }
}
