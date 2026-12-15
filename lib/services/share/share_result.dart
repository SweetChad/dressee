/// Outcome of a share attempt.
enum ShareStatus {
  /// The system share sheet was shown / the content was handed off.
  shared,

  /// The content (usually a link or text) was copied to the clipboard.
  copied,

  /// Sharing was unavailable; callers should fall back to copying.
  failed,
}

/// The result of a share attempt. Failures are reported here, never thrown,
/// so callers can gracefully fall back to copying a link or text.
class ShareResult {
  const ShareResult({required this.status, this.message});

  final ShareStatus status;
  final String? message;

  bool get isSuccess => status != ShareStatus.failed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShareResult &&
          other.status == status &&
          other.message == message;

  @override
  int get hashCode => Object.hash(status, message);

  @override
  String toString() => 'ShareResult(status: ${status.name}, message: $message)';
}
