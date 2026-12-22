import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


// Mirrors the local (SharedPreferences) prayer/confession streak into
// users/{uid} so Family Mode can show every member's streak without them
// needing to be online at the same moment. Fire-and-forget: a signed-out
// user or a failed write must never interrupt the local-first streak flow
// that already succeeded, so failures are swallowed silently.
Future<void> dualWriteStreakToFirestore(int streak, int longest, String lastCheckInDate) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;
  try {
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'currentStreak': streak,
      'longestStreak': longest,
      'lastCheckInDate': lastCheckInDate,
    });
  } catch (_) {
    // Offline, no Firestore doc yet, or a transient error — the local
    // streak already saved successfully, so there's nothing to roll back.
  }
}
