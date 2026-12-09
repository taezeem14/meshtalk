import 'package:meta/meta.dart';

/// Immutable summary snapshot of a nearby or recently connected mesh peer.
@immutable
final class PeerSummary {
  const PeerSummary({
    required this.peerId,
    required this.lastSeenEpochMs,
    this.sessionIdHex = '',
    this.isConnected = false,
    this.envelopesSent = 0,
    this.envelopesReceived = 0,
    this.misbehaviorScore = 0,
  });

  final String peerId;
  final String sessionIdHex;
  final bool isConnected;
  final int lastSeenEpochMs;
  final int envelopesSent;
  final int envelopesReceived;
  final int misbehaviorScore;

  PeerSummary copyWith({
    String? peerId,
    String? sessionIdHex,
    bool? isConnected,
    int? lastSeenEpochMs,
    int? envelopesSent,
    int? envelopesReceived,
    int? misbehaviorScore,
  }) {
    return PeerSummary(
      peerId: peerId ?? this.peerId,
      sessionIdHex: sessionIdHex ?? this.sessionIdHex,
      isConnected: isConnected ?? this.isConnected,
      lastSeenEpochMs: lastSeenEpochMs ?? this.lastSeenEpochMs,
      envelopesSent: envelopesSent ?? this.envelopesSent,
      envelopesReceived: envelopesReceived ?? this.envelopesReceived,
      misbehaviorScore: misbehaviorScore ?? this.misbehaviorScore,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PeerSummary &&
        other.peerId == peerId &&
        other.sessionIdHex == sessionIdHex &&
        other.isConnected == isConnected &&
        other.lastSeenEpochMs == lastSeenEpochMs &&
        other.envelopesSent == envelopesSent &&
        other.envelopesReceived == envelopesReceived &&
        other.misbehaviorScore == misbehaviorScore;
  }

  @override
  int get hashCode => Object.hash(
    peerId,
    sessionIdHex,
    isConnected,
    lastSeenEpochMs,
    envelopesSent,
    envelopesReceived,
    misbehaviorScore,
  );

  @override
  String toString() {
    final safeSession = sessionIdHex.length > 8
        ? '${sessionIdHex.substring(0, 8)}...'
        : sessionIdHex;
    return 'PeerSummary('
        'peerId: $peerId, '
        'sessionId: $safeSession, '
        'isConnected: $isConnected, '
        'lastSeenEpochMs: $lastSeenEpochMs, '
        'envelopesSent: $envelopesSent, '
        'envelopesReceived: $envelopesReceived, '
        'misbehaviorScore: $misbehaviorScore)';
  }
}
