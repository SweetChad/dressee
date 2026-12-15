/// Controls whether optional cloud synchronization is active.
///
/// Synchronization is off by default and only runs when it is explicitly
/// enabled for a non-blank account.
class SyncSettings {
  const SyncSettings({this.enabled = false, this.accountId});

  final bool enabled;
  final String? accountId;

  /// Whether sync should run: enabled with a non-blank account id.
  bool get isActive {
    final account = accountId;
    return enabled && account != null && account.trim().isNotEmpty;
  }

  SyncSettings copyWith({bool? enabled, String? accountId}) {
    return SyncSettings(
      enabled: enabled ?? this.enabled,
      accountId: accountId ?? this.accountId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncSettings &&
          other.enabled == enabled &&
          other.accountId == accountId;

  @override
  int get hashCode => Object.hash(enabled, accountId);

  @override
  String toString() => 'SyncSettings(enabled: $enabled, accountId: $accountId)';
}
