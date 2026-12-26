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
  String? _loadError;
  String? _familyId;
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _busy = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _loadError = null; });
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) { setState(() => _loading = false); return; }
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (mounted) setState(() { _familyId = doc.data()?['familyId'] as String?; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _loadError = _firestoreErrorMessage(e, action:'load'); _loading = false; });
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
      if (e.status == 401) return 'Your session expired. Sign in again.';
      if (e.status == 403) return e.message == 'Profile required' ? 'Your cloud profile is incomplete. Please finish account setup.' : 'Verify your email and sign in again.';
      if (e.status == 404 && e.message != 'Invalid invite code') return 'The family service is unavailable on this server. Try again after service is restored.';
      if (e.status == 404) return action == 'join' ? 'That invite code is invalid, expired or turned off. Ask the family manager for a new code.' : 'Family unavailable.';
      if (e.status == 409) return 'Check your current family before trying again.';
    }
    if (e is FirebaseException) {
      if (kDebugMode) debugPrint('Family $action failed — FirebaseException code=${e.code} ');
      switch (e.code) {
        case 'permission-denied':
          return 'You do not have access to this family right now. Please check that you are signed in, or ask a family member for a new invite.';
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
    if (kDebugMode) debugPrint('Family $action failed — error type: ${e.runtimeType}');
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
              : _loadError != null ? Center(child: TextButton(onPressed:_load,child:Text('$_loadError Retry')))
              : FirebaseAuth.instance.currentUser?.emailVerified != true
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
      TextButton(onPressed: () => YenefsAbatApp.requestSignIn(context, destination: FamilyScreen(isDark: widget.isDark)), child: const Text('Sign in · ይግቡ')),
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
      Text('በቤተሰብ ሆነው ይጸልዩ', style: TextStyle(fontSize: 13, color: c.goldText, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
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
                  ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors(widget.isDark).onGold))
                  : Text('Create Family', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))),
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
              child: Center(child: Text('Join Family', style: TextStyle(color: c.goldText, fontWeight: FontWeight.w700))),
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
  String? _groupError;
  final _requestCtrl = TextEditingController();
  String _inviteCode = '';
  DateTime? _inviteExpiresAt; // known only after a rotation in this session
  bool _inviteBusy = false;
  bool _sharingBusy = false;

  String? get _myUid => FirebaseAuth.instance.currentUser?.uid;
  /// The first UID in the ordered member list manages invitations.
  bool get _isManager => _group != null && _group!.memberUids.isNotEmpty && _group!.memberUids.first == _myUid;
  bool get _iShare => _members.any((m) => m.uid == _myUid && m.sharesActivity);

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
      // Only opted-in members carry currentStreak/lastCheckInDate; anyone
      // else (including legacy profiles) is rendered as private.
      final members = (result['members'] as List).map((raw) {
        final j = Map<String, dynamic>.from(raw as Map);
        final shares = j.containsKey('currentStreak') || j.containsKey('lastCheckInDate');
        return FamilyMember(
          uid: j['uid'] as String, name: (j['name'] as String?)?.trim().isNotEmpty == true ? j['name'] as String : 'Member',
          streak: shares ? (j['currentStreak'] as num? ?? 0).toInt() : 0,
          prayedToday: shares && j['lastCheckInDate'] == _todayKey,
          sharesActivity: shares,
        );
      }).toList();
      if (mounted) setState(() { _group = group; _members = members; _inviteCode = group.inviteCode; _loadingMembers = false; });
    } catch (e) {
      if (mounted) setState(() { _loadingMembers = false; _groupError = _familyError(e); });
    }
  }

  String _familyError(Object e) {
    if (e is BackendApiFailure) {
      if (e.status == 403) return 'Only the family manager can change invitations.';
      if (e.status == 429) return 'Too many attempts. Try again in a minute.';
      if (e.status == 401) return 'Please sign in again and retry.';
    }
    return 'Could not update the family. Check your connection and try again.';
  }

  void _toast(String msg) {
    final c = AppColors(widget.isDark);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: c.card, content: Text(msg, style: TextStyle(color: c.text))));
  }

  Future<void> _setSharing(bool share) async {
    if (_group == null || _sharingBusy) return;
    setState(() => _sharingBusy = true);
    try {
      await callBackendFunction('family', {'action': 'setSharing', 'familyId': _group!.id, 'shareActivity': share});
      await _loadGroup();
    } catch (e) {
      if (mounted) _toast(_familyError(e));
    } finally {
      if (mounted) setState(() => _sharingBusy = false);
    }
  }

  Future<void> _rotateInvite() async {
    if (_group == null || _inviteBusy) return;
    setState(() => _inviteBusy = true);
    try {
      final r = await callBackendFunction('family', {'action': 'rotateInvite', 'familyId': _group!.id});
      final ms = r['expiresAt'];
      if (mounted) {
        setState(() {
          _inviteCode = (r['inviteCode'] as String?) ?? '';
          _inviteExpiresAt = ms is num ? DateTime.fromMillisecondsSinceEpoch(ms.toInt()) : null;
        });
      }
    } catch (e) {
      // A retry may already have rotated on the server: refresh the code.
      if (mounted) { _toast(_familyError(e)); await _loadGroup(); }
    } finally {
      if (mounted) setState(() => _inviteBusy = false);
    }
  }

  Future<void> _revokeInvite() async {
    if (_group == null || _inviteBusy) return;
    final ok = await showConfirmDialog(context,
      isDark: widget.isDark,
      title: 'Turn off invitations?',
      message: 'The current code will stop working. Existing members stay in the family. You can create a new code later.',
      confirmLabel: 'Turn off',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _inviteBusy = true);
    try {
      await callBackendFunction('family', {'action': 'revokeInvite', 'familyId': _group!.id});
      if (mounted) setState(() { _inviteCode = ''; _inviteExpiresAt = null; });
    } catch (e) {
      if (mounted) { _toast(_familyError(e)); await _loadGroup(); }
    } finally {
      if (mounted) setState(() => _inviteBusy = false);
    }
  }

  String _formatExpiry(DateTime t) {
    final hh = t.hour.toString().padLeft(2, '0'), mm = t.minute.toString().padLeft(2, '0');
    return '${englishMonthsShort[t.month - 1]} ${t.day}, $hh:$mm';
  }

  Future<void> _leaveFamily() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _group == null) return;
    final ok = await showConfirmDialog(context,
      isDark: widget.isDark,
      title: 'Leave this family?',
      message: 'You will stop seeing its members and prayer requests. Prayer requests you already posted stay visible to the family.',
      confirmLabel: 'Leave',
      destructive: true,
    );
    if (!ok) return;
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
            const SizedBox(height: 4),
            Text('Your name and this request will be visible to every member of this family.',
                style: TextStyle(color: c.muted, fontSize: 12, height: 1.4)),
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
                child: Center(child: Text('Share with Family', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))),
              ),
            ),
            const SizedBox(height: 10),
          ]),
        ),
      ),
    );
  }

  Widget _inviteCard(AppColors c) {
    final hasCode = _inviteCode.isNotEmpty;
    return SectionCard(
      isDark: widget.isDark,
      highlight: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(_group!.name, style: TextStyle(color: c.text, fontWeight: FontWeight.w800, fontSize: 17))),
          if (hasCode)
            IconButton(
              tooltip: 'Share invite code',
              onPressed: () => Share.share('Join our family on Yenefs Abat with invite code $_inviteCode'
                  '${_inviteExpiresAt != null ? ' (valid until ${_formatExpiry(_inviteExpiresAt!)})' : ''}.'),
              icon: Icon(Icons.share_outlined, color: c.goldText),
            ),
        ]),
        const SizedBox(height: 6),
        if (hasCode) ...[
          Text('Invite code', style: TextStyle(color: c.muted, fontSize: 12)),
          SelectableText(_inviteCode, style: TextStyle(color: c.text, fontSize: 20, letterSpacing: 3, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            _inviteExpiresAt != null
                ? 'Valid until ${_formatExpiry(_inviteExpiresAt!)} · anyone with this code can join until then.'
                : 'Codes are valid for 24 hours after they are created. Anyone with the code can join until it expires or is turned off.',
            style: TextStyle(color: c.muted, fontSize: 12, height: 1.4),
          ),
        ] else
          Text(_isManager ? 'Invitations are off. Create a code to invite someone.' : 'Invitations are off. Ask the family manager for a new code.',
              style: TextStyle(color: c.muted, fontSize: 12.5, height: 1.4)),
        if (_isManager) ...[
          if (hasCode && _inviteExpiresAt == null) ...[
            const SizedBox(height: 6),
            Text('If this code no longer works (older codes have no expiry), create a new one.',
                style: TextStyle(color: c.goldText, fontSize: 12, height: 1.4)),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: _inviteBusy ? null : _rotateInvite,
              icon: _inviteBusy
                  ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c.gold))
                  : const Icon(Icons.autorenew_rounded, size: 18),
              label: Text(hasCode ? 'New code' : 'Create code'),
            )),
            if (hasCode) ...[
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton.icon(
                onPressed: _inviteBusy ? null : _revokeInvite,
                icon: Icon(Icons.link_off_rounded, size: 18, color: c.red),
                label: Text('Turn off', style: TextStyle(color: c.red)),
                style: OutlinedButton.styleFrom(side: BorderSide(color: c.red.withAlpha(140))),
              )),
            ],
          ]),
        ],
      ]),
    );
  }

  Widget _sharingCard(AppColors c) => SectionCard(
    isDark: widget.isDark,
    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Share my streak with this family', style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 2),
        Text('Off by default. When on, members see your streak and whether you prayed today. Turning it off stops sharing, but can\'t undo what others already saw.',
            style: TextStyle(color: c.muted, fontSize: 12, height: 1.4)),
      ])),
      const SizedBox(width: 8),
      _sharingBusy
          ? Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: c.gold)))
          : Switch(value: _iShare, onChanged: _setSharing),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    if (_group == null && !_loadingMembers) {
      return Center(child: TextButton(onPressed: _loadGroup, child: Text('${_groupError ?? 'Could not load family.'} Retry')));
    }
    if (_group == null) return Center(child: CircularProgressIndicator(color: c.gold));
    final feast = nextMajorFeast();
    return RefreshIndicator(
      color: c.gold,
      onRefresh: _loadGroup,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _inviteCard(c),
          const SizedBox(height: 14),
          _sharingCard(c),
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
                    CircleAvatar(radius: 18, backgroundColor: c.goldBg, child: Text(m.name.isNotEmpty ? m.name[0].toUpperCase() : '?', style: TextStyle(color: c.goldText, fontWeight: FontWeight.w700))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.uid == _myUid ? '${m.name} (you)' : m.name, style: TextStyle(color: c.text, fontWeight: FontWeight.w700, fontSize: 14)),
                      if (m.sharesActivity)
                        Text('🔥 ${m.streak} day streak', style: TextStyle(color: c.muted, fontSize: 12))
                      else
                        Row(children: [
                          Icon(Icons.lock_outline_rounded, size: 13, color: c.muted),
                          const SizedBox(width: 4),
                          Text('Activity private · የግል', style: TextStyle(color: c.muted, fontSize: 12)),
                        ]),
                    ])),
                    if (m.uid == _group!.memberUids.first)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Tooltip(message: 'Manages invitations', child: Icon(Icons.vpn_key_outlined, size: 16, color: c.goldText)),
                      ),
                    if (m.sharesActivity && m.prayedToday)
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
                  Text('New', style: TextStyle(color: c.goldText, fontSize: 11, fontWeight: FontWeight.w700)),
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
                            child: Text('🙏 ${prayed ? "Prayed" : "I prayed for this"} (${r.prayedCount})', style: TextStyle(color: prayed ? c.green : c.goldText, fontSize: 11, fontWeight: FontWeight.w700)),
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
