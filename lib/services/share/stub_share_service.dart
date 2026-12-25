import 'package:dressee/l10n/l10n.dart';

import 'share_payload.dart';
import 'share_result.dart';
import 'share_service.dart';

/// A deterministic [ShareService] used until platform sharing is wired in.
///
/// It records every call in [calls], optionally waits [delay], and returns
/// either a per-title [overrides] result or a result with the configured
/// [status]. Failures are returned, never thrown, so callers can fall back to
/// copying a link or text.
class StubShareService implements ShareService {
  StubShareService({
    this.status = ShareStatus.shared,
    Map<String, ShareResult>? overrides,
    this.delay = Duration.zero,
  }) : _overrides = Map<String, ShareResult>.unmodifiable(
         overrides ?? const <String, ShareResult>{},
       );

  final ShareStatus status;
  final Map<String, ShareResult> _overrides;
  final Duration delay;

  /// Records every valid share call in order.
  final List<SharePayload> calls = <SharePayload>[];

  @override
  Future<ShareResult> share(SharePayload payload) async {
    _validate(payload);
    calls.add(payload);

    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    final override = _overrides[payload.title];
    if (override != null) {
      return override;
    }

    return ShareResult(status: status, message: _messageFor(status));
  }

  void _validate(SharePayload payload) {
    if (payload.title.trim().isEmpty) {
      throw ArgumentError.value(payload.title, 'title', 'must not be blank');
    }
    if (payload.text.trim().isEmpty) {
      throw ArgumentError.value(payload.text, 'text', 'must not be blank');
    }
  }

  String _messageFor(ShareStatus status) {
    switch (status) {
      case ShareStatus.shared:
        return appStrings.shareSent;
      case ShareStatus.copied:
        return appStrings.shareLinkCopied;
      case ShareStatus.failed:
        return appStrings.shareFailed;
    }
  }
}
