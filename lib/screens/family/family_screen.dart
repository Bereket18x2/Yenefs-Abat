import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// FAMILY MODE — shared streaks & prayer requests
// ═══════════════════════════════════════════════

class FamilyScreen extends StatefulWidget {
  final bool isDark;
  const FamilyScreen({super.key, required this.isDark});
  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  bool _loading = true;
  String? _familyId;
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _busy = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) { setState(() => _loading = false); return; }
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      setState(() { _familyId = doc.data()?['familyId'] as String?; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _createFamily() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final name = _nameCtrl.text.trim();
    if (uid == null) { _showError('Please sign in before creating a family.'); return; }
    if (name.isEmpty || name.length > 80) { _showError('Enter a family name of 1–80 characters.'); return; }
    setState(() => _busy = true);
    try {
      final result = await callBackendFunction('family', {'action': 'create', 'name': name});
      final familyId = result['familyId'] as String;
      if (mounted) setState(() { _familyId = familyId; _busy = false; });
    } catch (e) {
      if (mounted) { setState(() => _busy = false); _showError(_firestoreErrorMessage(e, action: 'create')); }
    }
  }

  Future<void> _joinFamily() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final code = _codeCtrl.text.trim().toUpperCase();
    if (uid == null) { _showError('Please sign in before joining a family.'); return; }
    if (code.isEmpty) { _showError('Please enter an invite code.'); return; }
    setState(() => _busy = true);
    try {
      final result = await callBackendFunction('family', {'action': 'join', 'code': code});
      final familyId = result['familyId'] as String;
      if (mounted) setState(() { _familyId = familyId; _busy = false; });
    } catch (e) {
      if (mounted) { setState(() => _busy = false); _showError(_firestoreErrorMessage(e, action: 'join')); }
    }
  }

  /// Maps a Firestore failure to what actually happened instead of a
  /// generic "connection" message — logs the real FirebaseException code
  /// so it shows up in `flutter logs`/Logcat for debugging.
  String _firestoreErrorMessage(Object e, {required String action}) {
    if (e is BackendApiFailure) {
      if (e.status == 429) return 'Too many attempts. Try again later.';
      if (e.status == 404) return 'Family or invite unavailable.';
      if (e.status == 409) return 'Check your current family before trying again.';
    }
    if (e is FirebaseException) {
      if (kDebugMode) debugPrint('Family $action failed — FirebaseException code=${e.code} message=${e.message}');
      switch (e.code) {
        case 'permission-denied':
          return "Permission denied. Your Firestore security rules may not be published yet — see firestore.rules and run 'firebase deploy --only firestore:rules'.";
        case 'unavailable':
        case 'network-request-failed':
        case 'deadline-exceeded':
          return 'You appear to be offline. Please check your connection and try again.';
        case 'unauthenticated':
          return 'Please sign in and try again.';
        default:
          return 'Could not $action the family (${e.code}). Please try again.';
      }
    }
    if (kDebugMode) debugPrint('Family $action failed — non-Firebase error: $e');
    return 'Could not $action the family. Please try again.';
  }

  void _showError(String msg) {
    final c = AppColors(widget.isDark);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: c.card, content: Text(msg, style: TextStyle(color: c.text))));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        Container(
          color: c.hero, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(children: [
            GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('FAMILY', style: TextStyle(fontSize: 16, color: c.text, letterSpacing: 2, fontWeight: FontWeight.w800)),
              Text('ቤተሰብ', style: TextStyle(fontSize: 13, color: c.muted, fontStyle: FontStyle.italic)),
            ]),
          ]),
        ),
        ManuscriptBand(isDark: widget.isDark),
        Expanded(
          child: _loading
              ? Center(child: CircularProgressIndicator(color: c.gold))
              : FirebaseAuth.instance.currentUser == null
                  ? _signInPrompt(c)
                  : (_familyId == null
                      ? _noFamilyView(c)
                      : _FamilyGroupView(isDark: widget.isDark, familyId: _familyId!, onLeft: () => setState(() => _familyId = null))),
        ),
      ])),
    );
  }

  Widget _signInPrompt(AppColors c) => Center(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('👨‍👩‍👧‍👦', style: TextStyle(fontSize: 48)),
      const SizedBox(height: 16),
      Text('Sign in to use Family Mode', style: TextStyle(fontSize: 15, color: c.muted, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
    ]),
  ));

  Widget _noFamilyView(AppColors c) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Column(children: [
      const SizedBox(height: 10),
      const Text('👨‍👩‍👧‍👦', style: TextStyle(fontSize: 56)),
      const SizedBox(height: 16),
      Text('Pray together as a family', style: TextStyle(fontSize: 18, color: c.text, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
      Text('በቤተሰብ ሆነው ይጸልዩ', style: TextStyle(fontSize: 13, color: c.gold, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
      const SizedBox(height: 28),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Create a Family', style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          TextField(
            controller: _nameCtrl, style: TextStyle(color: c.text),
            decoration: InputDecoration(
              hintText: 'Family name', hintStyle: TextStyle(color: c.muted),
              filled: true, fillColor: c.bg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.gold, width: 1.5)),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _busy ? null : _createFamily,
            child: Container(
              width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: c.gold.withAlpha(_busy ? 160 : 255), borderRadius: BorderRadius.circular(10)),
              child: Center(child: _busy
                  ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: widget.isDark ? const Color(0xFF1B120B) : Colors.white))
                  : Text('Create Family', style: TextStyle(color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, fontWeight: FontWeight.w700))),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 20),
      Row(children: [Expanded(child: Divider(color: c.border)), Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('OR', style: TextStyle(color: c.muted, fontSize: 12))), Expanded(child: Divider(color: c.border))]),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Join a Family', style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          TextField(
            controller: _codeCtrl, style: TextStyle(color: c.text, letterSpacing: 3), textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'Invite code', hintStyle: TextStyle(color: c.muted),
              filled: true, fillColor: c.bg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.gold, width: 1.5)),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _busy ? null : _joinFamily,
            child: Container(
              width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.gold, width: 0.5)),
              child: Center(child: Text('Join Family', style: TextStyle(color: c.gold, fontWeight: FontWeight.w700))),
            ),
          ),
        ]),
      ),
    ]),
  );
}

class _FamilyGroupView extends StatefulWidget {
  final bool isDark;
  final String familyId;
  final VoidCallback onLeft;
  const _FamilyGroupView({required this.isDark, required this.familyId, required this.onLeft});
  @override
  State<_FamilyGroupView> createState() => _FamilyGroupViewState();
}

class _FamilyGroupViewState extends State<_FamilyGroupView> {
  FamilyGroup? _group;
  List<FamilyMember> _members = [];
  bool _loadingMembers = true;
  final _requestCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _loadGroup(); }

  String get _todayKey {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadGroup() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('families').doc(widget.familyId).get();
      if (!doc.exists) throw StateError('Family unavailable');
      final group = FamilyGroup.fromDoc(doc);
      final result = await callBackendFunction('family', {'action': 'members', 'familyId': group.id});
      final members = (result['members'] as List).map((j) => FamilyMember(
        uid: j['uid'] as String, name: j['name'] as String? ?? 'Member',
        streak: j['currentStreak'] as int? ?? 0, prayedToday: j['lastCheckInDate'] == _todayKey,
      )).toList();
      if (mounted) setState(() { _group = group; _members = members; _loadingMembers = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingMembers = false);
    }
  }

  Future<void> _leaveFamily() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _group == null) return;
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    batch.update(db.collection('families').doc(_group!.id), {'memberUids': FieldValue.arrayRemove([uid])});
    batch.update(db.collection('users').doc(uid), {'familyId': null});
    await batch.commit();
    widget.onLeft();
  }

  Future<void> _postRequest() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final text = _requestCtrl.text.trim();
    if (uid == null || text.isEmpty || _group == null) return;
    final me = _members.firstWhere((m) => m.uid == uid, orElse: () => FamilyMember(uid: uid, name: 'Member', streak: 0, prayedToday: false));
    await FirebaseFirestore.instance.collection('families').doc(_group!.id).collection('prayerRequests').add({
      'authorUid': uid, 'authorName': me.name, 'text': text,
      'createdAt': FieldValue.serverTimestamp(), 'prayedByUids': <String>[],
    });
    _requestCtrl.clear();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _prayFor(PrayerRequest r) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _group == null || r.prayedByUids.contains(uid)) return;
    await FirebaseFirestore.instance.collection('families').doc(_group!.id).collection('prayerRequests').doc(r.id)
        .update({'prayedByUids': FieldValue.arrayUnion([uid])});
  }

  void _showNewRequestSheet() {
    final c = AppColors(widget.isDark);
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: c.card, borderRadius: const BorderRadius.vertical(top: Radius.circular(22))),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 38, height: 4, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)))),
            Text('New Prayer Request', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 12),
            TextField(
              controller: _requestCtrl, maxLength: 1000, maxLines: 3, style: TextStyle(color: c.text),
              decoration: InputDecoration(
                hintText: 'What would you like your family to pray for?', hintStyle: TextStyle(color: c.muted),
                filled: true, fillColor: c.bg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.gold, width: 1.5)),
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _postRequest,
              child: Container(
                width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(10)),
                child: Center(child: Text('Share with Family', style: TextStyle(color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, fontWeight: FontWeight.w700))),
              ),
            ),
            const SizedBox(height: 10),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    if (_group == null && !_loadingMembers) {
      return Center(child: TextButton(onPressed: _loadGroup, child: const Text('Could not load this family. Retry')));
    }
    if (_group == null) return Center(child: CircularProgressIndicator(color: c.gold));
    final feast = nextMajorFeast();
    return RefreshIndicator(
      color: c.gold,
      onRefresh: _loadGroup,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFE3C878), Color(0xFFC9A84C), Color(0xFFA98937)]), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_group!.name, style: TextStyle(color: widget.isDark ? const Color(0xFF1B120B) : Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 4),
                Text('Invite code: ${_group!.inviteCode}',
                    style: TextStyle(color: (widget.isDark ? const Color(0xFF1B120B) : Colors.white).withAlpha(220), fontSize: 13, letterSpacing: 1.5, fontWeight: FontWeight.w600)),
              ])),
              GestureDetector(
                onTap: () => Share.share('Join our family on Yenefs Abat! Use invite code: ${_group!.inviteCode}'),
                child: Icon(Icons.share, color: widget.isDark ? const Color(0xFF1B120B) : Colors.white),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.gold, width: 0.5)),
            child: Row(children: [
              const Text('🕊️', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(child: Text(
                feast.daysRemaining == 0 ? '${feast.nameEn} is today! ${feast.nameAm}' : '${feast.daysRemaining} days until ${feast.nameEn} — ${feast.nameAm}',
                style: TextStyle(color: c.text, fontSize: 13, fontWeight: FontWeight.w600),
              )),
            ]),
          ),
          const SizedBox(height: 14),
          Text('MEMBERS', style: TextStyle(fontSize: 12, color: c.muted, letterSpacing: 2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (_loadingMembers)
            Center(child: CircularProgressIndicator(color: c.gold))
          else
            ..._members.map((m) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border, width: 0.5)),
                  child: Row(children: [
                    CircleAvatar(radius: 18, backgroundColor: c.goldBg, child: Text(m.name.isNotEmpty ? m.name[0].toUpperCase() : '?', style: TextStyle(color: c.gold, fontWeight: FontWeight.w700))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.name, style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 14)),
                      Text('🔥 ${m.streak} day streak', style: TextStyle(color: c.muted, fontSize: 12)),
                    ])),
                    if (m.prayedToday)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: c.green.withAlpha(30), borderRadius: BorderRadius.circular(10)),
                        child: Text('✓ Prayed Today', style: TextStyle(color: c.green, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                  ]),
                )),
          const SizedBox(height: 8),
          Row(children: [
            Text('PRAYER REQUESTS', style: TextStyle(fontSize: 12, color: c.muted, letterSpacing: 2, fontWeight: FontWeight.w700)),
            const Spacer(),
            GestureDetector(
              onTap: _showNewRequestSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.gold, width: 0.5)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add, color: c.gold, size: 14),
                  const SizedBox(width: 4),
                  Text('New', style: TextStyle(color: c.gold, fontSize: 11, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('families').doc(_group!.id).collection('prayerRequests').orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return Center(child: CircularProgressIndicator(color: c.gold));
              final requests = snap.data!.docs.map((d) => PrayerRequest.fromDoc(d)).toList();
              if (requests.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Column(children: [
                    const Text('🙏', style: TextStyle(fontSize: 36)),
                    const SizedBox(height: 10),
                    Text('No prayer requests yet', style: TextStyle(color: c.muted, fontSize: 13, fontStyle: FontStyle.italic)),
                  ])),
                );
              }
              final weekAgo = DateTime.now().subtract(const Duration(days: 7));
              final weeklyTotal = requests.where((r) => r.createdAt != null && r.createdAt!.isAfter(weekAgo)).fold<int>(0, (acc, r) => acc + r.prayedCount);
              final uid = FirebaseAuth.instance.currentUser?.uid;
              return Column(children: [
                if (weeklyTotal > 0)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    width: double.infinity,
                    decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(12)),
                    child: Text('Your family prayed $weeklyTotal times this week 🕊️', textAlign: TextAlign.center, style: TextStyle(color: c.text, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                ...requests.map((r) {
                  final prayed = uid != null && r.prayedByUids.contains(uid);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border, width: 0.5)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r.text, style: TextStyle(color: c.text, fontSize: 13.5, height: 1.5)),
                      const SizedBox(height: 8),
                      Row(children: [
                        Text('— ${r.authorName}', style: TextStyle(color: c.muted, fontSize: 11, fontStyle: FontStyle.italic)),
                        const Spacer(),
                        GestureDetector(
                          onTap: prayed ? null : () => _prayFor(r),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: prayed ? c.green.withAlpha(30) : c.goldBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: prayed ? c.green : c.gold, width: 0.5),
                            ),
                            child: Text('🙏 ${prayed ? "Prayed" : "I prayed for this"} (${r.prayedCount})', style: TextStyle(color: prayed ? c.green : c.gold, fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ]),
                    ]),
                  );
                }),
              ]);
            },
          ),
          const SizedBox(height: 20),
          Center(child: TextButton(onPressed: _leaveFamily, child: Text('Leave Family', style: TextStyle(color: c.red, fontSize: 13)))),
        ],
      ),
    );
  }
}
