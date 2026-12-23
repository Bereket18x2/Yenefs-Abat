
import 'package:cloud_firestore/cloud_firestore.dart';


// ═══════════════════════════════════════════════
// FAMILY / GROUP MODE
// ═══════════════════════════════════════════════

class FamilyGroup {
  final String id; // Firestore doc id, not stored in the doc body itself
  final String name;
  final String createdBy;
  final List<String> memberUids;
  final String inviteCode;
  final DateTime? createdAt;
  const FamilyGroup({
    required this.id, required this.name, required this.createdBy,
    required this.memberUids, required this.inviteCode, this.createdAt,
  });
  factory FamilyGroup.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final j = doc.data() ?? {};
    return FamilyGroup(
      id: doc.id,
      name: j['name'] ?? '',
      createdBy: j['createdBy'] ?? '',
      memberUids: List<String>.from(j['memberUids'] ?? const []),
      inviteCode: j['inviteCode'] ?? '',
      createdAt: (j['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// A family member's display info, assembled by reading users/{uid} for
/// each uid in a FamilyGroup.memberUids — not a Firestore doc of its own.
class FamilyMember {
  final String uid;
  final String name;
  final int streak;
  final bool prayedToday;
  /// False unless the member opted in to share activity with this family.
  /// When false, [streak]/[prayedToday] carry no information and the UI
  /// shows the member's activity as private (Phase 1.1 contract).
  final bool sharesActivity;
  const FamilyMember({required this.uid, required this.name, required this.streak, required this.prayedToday, this.sharesActivity = false});
}

class PrayerRequest {
  final String id;
  final String authorUid;
  final String authorName;
  final String text;
  final DateTime? createdAt;
  final List<String> prayedByUids;
  const PrayerRequest({
    required this.id, required this.authorUid, required this.authorName,
    required this.text, this.createdAt, required this.prayedByUids,
  });
  int get prayedCount => prayedByUids.length;
  factory PrayerRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final j = doc.data() ?? {};
    return PrayerRequest(
      id: doc.id,
      authorUid: j['authorUid'] ?? '',
      authorName: j['authorName'] ?? '',
      text: j['text'] ?? '',
      createdAt: (j['createdAt'] as Timestamp?)?.toDate(),
      prayedByUids: List<String>.from(j['prayedByUids'] ?? const []),
    );
  }
}
