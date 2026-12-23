import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:yenefs_abat/app_exports.dart';

class MoreScreen extends StatefulWidget {
  final bool isDark;
  /// Called after sign-out so the app shell can return to the sign-in
  /// screen. When null (e.g. in the preview gallery) the old behaviour of
  /// rebuilding the app from the root is kept.
  final VoidCallback? onSignedOut;
  const MoreScreen({super.key, required this.isDark, this.onSignedOut});
  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _notificationsEnabled = true;
  /// An earlier deletion attempt for this account whose outcome is unknown.
  bool _deletionUnfinished = false;
  double _fontSize = 1.0;
  UserProfile? _profile;

  @override
  void initState() { super.initState(); _loadPrefs(); _checkPendingDeletion(); }

  Future<void> _checkPendingDeletion() async {
    final p = await AccountDeletionService.pending();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (mounted) setState(() => _deletionUnfinished = p != null && !p.accepted && p.uid == uid);
  }

  Future<void> _startAccountDeletion() async {
    final c = AppColors(widget.isDark);
    final proceed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete your account?'),
      content: SingleChildScrollView(child: Text(
        'This permanently deletes your Yenefs Abat account:\n'
        '• your profile and sign-in\n'
        '• your family memberships, the prayer requests you posted and your "prayed" reactions\n'
        '• your assistant usage records\n\n'
        'On this phone we also erase your confession list and notes, saved confessions, reflections, chat history and reminders.\n\n'
        'Other family members keep their own records. Copies, screenshots or messages others already saved cannot be recalled, and backups may take time to expire.\n\n'
        'መለያዎ እና መረጃዎ በቋሚነት ይሰረዛሉ። ይህ ሊቀለበስ አይችልም።',
        style: TextStyle(color: c.text, fontSize: 13.5, height: 1.5),
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: TextStyle(color: c.muted))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(backgroundColor: c.red, foregroundColor: c.onPrimary),
          child: const Text('Continue'),
        ),
      ],
    ));
    if (proceed != true || !mounted) return;
    await _askPasswordAndErase();
  }

  Future<void> _askPasswordAndErase() async {
    final c = AppColors(widget.isDark);
    final ctrl = TextEditingController();
    final password = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Confirm with your password'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('For your protection, enter your password to permanently delete the account.', style: TextStyle(color: c.muted, fontSize: 13, height: 1.4)),
        const SizedBox(height: 12),
        TextField(controller: ctrl, obscureText: true, autofocus: true, autocorrect: false, enableSuggestions: false,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(hintText: 'Password')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: c.muted))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, ctrl.text),
          style: FilledButton.styleFrom(backgroundColor: c.red, foregroundColor: c.onPrimary),
          child: const Text('Delete permanently'),
        ),
      ],
    ));
    ctrl.dispose();
    if (password == null || password.isEmpty || !mounted) return;

    showDialog<void>(context: context, barrierDismissible: false, builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(content: Row(children: [
        CircularProgressIndicator(color: c.gold),
        const SizedBox(width: 18),
        const Expanded(child: Text('Deleting your account…')),
      ])),
    ));
    final result = await AccountDeletionService.erase(password: password);
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // progress dialog

    switch (result) {
      case ErasureResult.accepted:
        if (widget.onSignedOut != null) {
          widget.onSignedOut!();
        } else {
          Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const YenefsAbatApp()), (r) => false);
        }
      case ErasureResult.reauthFailed:
        _deletionMessage('That password did not work, or your sign-in expired. Nothing was deleted. Please try again.');
      case ErasureResult.unconfirmed:
        setState(() => _deletionUnfinished = true);
        _deletionMessage("We couldn't confirm the deletion request reached our servers. Check your connection and tap \"Finish deleting account\" to retry — it is safe to retry.");
      case ErasureResult.failed:
        _deletionMessage('The account could not be deleted right now. Nothing on this phone was removed. Please try again later.');
    }
  }

  void _deletionMessage(String msg) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Account deletion'),
      content: Text(msg),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ));
  }

  Future<void> _loadPrefs() async {
    final prefs = await AccountPreferences.load();
    final user = FirebaseAuth.instance.currentUser;
    Map<String, dynamic>? data;
    if (user != null) {
      try { data = (await FirebaseFirestore.instance.collection('users').doc(user.uid).get()).data(); }
      on FirebaseException { /* Profile details are optional when offline. */ }
    }
    if (!mounted) return;
    setState(() {
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
      _fontSize = prefs.getDouble('font_size') ?? 1.0;
      if (data != null) _profile = UserProfile.fromJson(data);
    });
  }

  Future<void> _saveNotif(bool val) async {
    final prefs = await AccountPreferences.load();
    await prefs.setBool('notifications_enabled', val);
    setState(() => _notificationsEnabled = val);
    if (!val) await notificationsPlugin.cancelAll();
  }

  Future<void> _saveAngelVisible(bool val) async {
    final prefs = await AccountPreferences.load();
    await prefs.setBool('angel_visible', val);
    angelVisibleNotifier.value = val;
  }

  Future<void> _saveFontSize(double val) async {
    final prefs = await AccountPreferences.load();
    await prefs.setDouble('font_size', val);
    setState(() => _fontSize = val);
    fontSizeNotifier.value = val;
  }

  Future<void> _logout() async {
    final ok = await showConfirmDialog(context,
      isDark: widget.isDark,
      title: 'Log out?',
      message: 'Your reminders on this phone will be turned off until you sign in again.\nከመለያዎ ይወጣሉ።',
      confirmLabel: 'Log Out',
      destructive: true,
    );
    if (!ok) return;
    try { await notificationsPlugin.cancelAll(); }
    finally { await FirebaseAuth.instance.signOut(); }
    if (!mounted) return;
    if (widget.onSignedOut != null) {
      widget.onSignedOut!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const YenefsAbatApp()),
      (route) => false,
    );
  }

  // Switch-based so release icon tree-shaking can trace literal icons.
  static IconData _themeIcon(ThemeMode m) {
    switch (m) {
      case ThemeMode.light: return Icons.light_mode_outlined;
      case ThemeMode.dark: return Icons.dark_mode_outlined;
      case ThemeMode.system: return Icons.brightness_auto_outlined;
    }
  }

  Widget _appearanceRow(AppColors c) => ValueListenableBuilder<ThemeMode>(
    valueListenable: themeModeNotifier,
    builder: (context, mode, _) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.contrast_rounded, color: c.gold, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Theme', style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600)),
            Text('ገጽታ — light, dark or follow your phone', style: TextStyle(fontSize: 12, color: c.muted)),
          ])),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              backgroundColor: c.bg,
              foregroundColor: c.muted,
              selectedBackgroundColor: c.goldBg,
              selectedForegroundColor: c.goldText,
              side: BorderSide(color: c.border),
              textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            segments: [
              for (final m in const [ThemeMode.system, ThemeMode.light, ThemeMode.dark])
                ButtonSegment(value: m, icon: Icon(_themeIcon(m), size: 18), label: Text(switch (m) {
                  ThemeMode.system => 'System',
                  ThemeMode.light => 'Light',
                  ThemeMode.dark => 'Dark',
                })),
            ],
            selected: {mode},
            onSelectionChanged: (s) => setThemeMode(s.first),
          ),
        ),
      ]),
    ),
  );

  Widget _profileCard(AppColors c) {
    final p = _profile;
    final name = (p?.name.trim().isNotEmpty ?? false) ? p!.name.trim() : 'Your account';
    final initials = p == null ? '' : name.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).take(2).map((s) => s.characters.first).join();
    return SectionCard(
      isDark: widget.isDark,
      framed: true,
      padding: const EdgeInsets.all(18),
      child: Row(children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(shape: BoxShape.circle, color: c.goldBg, border: Border.all(color: c.gold, width: 1.4)),
          alignment: Alignment.center,
          child: Text(initials.isEmpty ? '☩' : initials.toUpperCase(),
              style: TextStyle(fontSize: 20, color: c.goldText, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, color: c.text, fontWeight: FontWeight.w800)),
          if (p != null && p.role.isNotEmpty) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: c.goldBg, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.gold.withAlpha(120), width: 0.6)),
              child: Text(p.role, style: TextStyle(fontSize: 11.5, color: c.goldText, fontWeight: FontWeight.w700)),
            ),
          ],
          if (p != null && p.contact.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(p.contact, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.muted)),
          ],
        ])),
      ]),
    );
  }

  void _shareApp() {
    final c = AppColors(widget.isDark);
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Share Yenefs_Abat', style: TextStyle(color: c.text, fontWeight: FontWeight.w700)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Share this app with your friends and family:', style: TextStyle(color: c.muted, fontSize: 13)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
          child: SelectableText('https://play.google.com/store/apps/details?id=com.yenefsabat.yenefs_abat', style: TextStyle(fontSize: 12, color: c.goldText)),
        ),
        const SizedBox(height: 10),
        Text('You can also share via Xender, Bluetooth, WhatsApp, Telegram and other apps.', style: TextStyle(color: c.muted, fontSize: 12)),
      ]),
      actions: [GestureDetector(onTap: () => Navigator.pop(ctx), child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(8)), child: Text('OK', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))))],
    ));
  }

  void _showAbout() {
    final c = AppColors(widget.isDark);
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('About Yenefs_Abat', style: TextStyle(color: c.goldText, fontWeight: FontWeight.w800, fontSize: 18)),
      content: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 80, height: 80, decoration: const BoxDecoration(shape: BoxShape.circle), child: ClipOval(child: Image.asset('assets/images/logo.png', fit: BoxFit.cover)))),
        const SizedBox(height: 12),
        Text('English', style: TextStyle(color: c.goldText, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 6),
        Text('This app was created by students of Finote Yared Abenet School of Jemo Medhanialem, dedicated to Yeneta Yohannes — Teacher of the Abenet School and Scholar of Degua.', style: TextStyle(color: c.text, fontSize: 13, height: 1.6)),
        const SizedBox(height: 14),
        Text('አማርኛ', style: TextStyle(color: c.goldText, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 6),
        Text('ይህ መተግበሪያ በጀሞ መድኃኔዓለም የፍኖተ ያሬድ አቤኔት ትምህርት ቤት ተማሪዎች የተሠራ ሲሆን፣ ለ"የኔታ ዮሐንስ" — የአቤኔት ትምህርት ቤቱ መምህርና የድጓ ምሁር — የተሰጠ ትሩፋት ነው።', style: TextStyle(color: c.text, fontSize: 13, height: 1.6)),
        const SizedBox(height: 14),
        Container(height: 0.5, color: c.border),
        const SizedBox(height: 10),
        Text('Version 1.1.0', style: TextStyle(color: c.muted, fontSize: 12)),
      ])),
      actions: [GestureDetector(onTap: () => Navigator.pop(ctx), child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(8)), child: Text('Close', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))))],
    ));
  }

  void _showLicense() {
    final c = AppColors(widget.isDark);
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('MIT License', style: TextStyle(color: c.text, fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(child: Text(
        'Copyright (c) 2026 Finote Yared Abenet School\n\nPermission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files, to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software.\n\nTHE SOFTWARE IS PROVIDED AS IS, WITHOUT WARRANTY OF ANY KIND.',
        style: TextStyle(fontSize: 12, color: c.muted, height: 1.6),
      )),
      actions: [GestureDetector(onTap: () => Navigator.pop(ctx), child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: c.gold, borderRadius: BorderRadius.circular(8)), child: Text('Close', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(child: Column(children: [
        AppScreenHeader(title: 'Settings', subtitle: 'ቅንብሮች · profile, display & more', isDark: widget.isDark),
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(14, 16, 14, 14), child: Column(children: [
          _profileCard(c),
          _sectionLabel('APPEARANCE · ገጽታ', c),
          _settingsCard(c, children: [
            _appearanceRow(c),
            Divider(color: c.border, height: 0.5),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.format_size, color: c.gold, size: 20),
                  const SizedBox(width: 12),
                  Text('Text Size', style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text(_fontSize < 0.9 ? 'Small' : _fontSize > 1.1 ? 'Large' : 'Medium', style: TextStyle(fontSize: 12, color: c.goldText, fontWeight: FontWeight.w700)),
                ]),
                Slider(value: _fontSize, min: 0.8, max: 1.4, divisions: 6, label: '${(_fontSize * 100).round()}%', onChanged: _saveFontSize),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('ሀ A', style: TextStyle(fontSize: 11, color: c.muted)),
                  Text('ሀ A', style: TextStyle(fontSize: 18, color: c.muted, fontWeight: FontWeight.w700)),
                ]),
              ]),
            ),
            Divider(color: c.border, height: 0.5),
            ValueListenableBuilder<bool>(
              valueListenable: angelVisibleNotifier,
              builder: (context, visible, _) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  Icon(Icons.auto_awesome, color: c.gold, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('ሠናይ (Senay)', style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600)),
                    Text('Your floating spiritual friend', style: TextStyle(fontSize: 12, color: c.muted)),
                  ])),
                  Switch(value: visible, onChanged: _saveAngelVisible),
                ]),
              ),
            ),
          ]),
          _sectionLabel('NOTIFICATIONS', c),
          _settingsCard(c, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Icon(Icons.notifications_outlined, color: c.gold, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Prayer Notifications', style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600)),
                  Text('Church bell at prayer times', style: TextStyle(fontSize: 12, color: c.muted)),
                ])),
                Switch(value: _notificationsEnabled, onChanged: _saveNotif),
              ]),
            ),
          ]),
          _sectionLabel('SPIRITUAL LIFE', c),
          _settingsCard(c, children: [
            _actionRow('Focus Mode · የጸሎት ጊዜ', Icons.self_improvement_outlined, c, c.gold, () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => FocusSetupScreen(isDark: widget.isDark)))),
            Divider(color: c.border, height: 0.5),
            _actionRow('Fasting Tracker · ጾም', Icons.spa_outlined, c, c.gold, () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => FastingTrackerScreen(isDark: widget.isDark)))),
            Divider(color: c.border, height: 0.5),
            _actionRow('Achievements', Icons.emoji_events_outlined, c, c.gold, () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => AchievementsScreen(isDark: widget.isDark)))),
            Divider(color: c.border, height: 0.5),
            _actionRow('Family', Icons.groups_outlined, c, c.gold, () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => FamilyScreen(isDark: widget.isDark)))),
            Divider(color: c.border, height: 0.5),
            _actionRow('ሠናይ (Senay) — Ask a Question', Icons.chat_bubble_outline, c, c.gold, () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => AiAssistantScreen(isDark: widget.isDark)))),
            Divider(color: c.border, height: 0.5),
            _actionRow('Reflection Journal', Icons.menu_book_outlined, c, c.gold, () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => ReflectionJournalScreen(isDark: widget.isDark)))),
            Divider(color: c.border, height: 0.5),
            _actionRow('Support Yenefs Abat', Icons.favorite_outline, c, c.gold, () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => SupportUsScreen(isDark: widget.isDark)))),
          ]),
          _sectionLabel('APP', c),
          _settingsCard(c, children: [
            _actionRow('Rate Us', Icons.star_outline, c, c.gold, () {
              showDialog(context: context, builder: (ctx) => AlertDialog(
                backgroundColor: c.card,
                title: Text('Rate Yenefs_Abat', style: TextStyle(color: c.text, fontWeight: FontWeight.w700)),
                content: Text('Thank you! Please rate us on the Play Store.', style: TextStyle(color: c.muted, fontSize: 13)),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text('OK', style: TextStyle(color: c.goldText)))],
              ));
            }),
            Divider(color: c.border, height: 0.5),
            _actionRow('Share App', Icons.share_outlined, c, c.gold, _shareApp),
            Divider(color: c.border, height: 0.5),
            _actionRow('Contact Us', Icons.email_outlined, c, c.gold, () {
              showDialog(context: context, builder: (ctx) => AlertDialog(
                backgroundColor: c.card,
                title: Text('Contact Us', style: TextStyle(color: c.text, fontWeight: FontWeight.w700)),
                content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Send us an email:', style: TextStyle(color: c.muted, fontSize: 13)),
                  const SizedBox(height: 8),
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: c.border)),
                    child: SelectableText('yenefsabat@gmail.com', style: TextStyle(color: c.goldText, fontSize: 14, fontWeight: FontWeight.w600))),
                  const SizedBox(height: 8),
                  Text('Tap and hold the email to copy it.', style: TextStyle(color: c.muted, fontSize: 12)),
                ]),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text('OK', style: TextStyle(color: c.goldText)))],
              ));
            }),
          ]),
          _sectionLabel('INFORMATION', c),
          _settingsCard(c, children: [
            _actionRow('About Us', Icons.info_outline, c, c.gold, _showAbout),
            Divider(color: c.border, height: 0.5),
            _actionRow('License (MIT)', Icons.description_outlined, c, c.gold, _showLicense),
            Divider(color: c.border, height: 0.5),
            _actionRow('Website', Icons.language_outlined, c, c.gold, () =>
              launchUrl(Uri.parse('https://yenefsabat.com'), mode: LaunchMode.externalApplication)),
          ]),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _logout,
              icon: Icon(Icons.logout_rounded, color: c.red, size: 20),
              label: Text('Log Out · ውጣ', style: TextStyle(color: c.red, fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(side: BorderSide(color: c.red.withAlpha(140))),
            ),
          ),
          if (_deletionUnfinished) ...[
            const SizedBox(height: 14),
            SectionCard(
              isDark: widget.isDark,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('An account deletion request was not confirmed.', style: TextStyle(color: c.text, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('Retrying is safe — it sends the same request again.', style: TextStyle(color: c.muted, fontSize: 12.5)),
                const SizedBox(height: 10),
                PrimaryButton(isDark: widget.isDark, label: 'Finish deleting account', onPressed: _askPasswordAndErase),
              ]),
            ),
          ],
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: _startAccountDeletion,
            icon: Icon(Icons.person_remove_outlined, color: c.red, size: 18),
            label: Text('Delete account · መለያ ሰርዝ', style: TextStyle(color: c.red, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 14),
          Text('Yenefs Abat v1.1.0', style: TextStyle(fontSize: 11, color: c.muted, fontStyle: FontStyle.italic)),
          Text('Made with love for EOTC faithful', style: TextStyle(fontSize: 11, color: c.muted, fontStyle: FontStyle.italic)),
          const SizedBox(height: 16),
        ]))),
      ])),
    );
  }

  Widget _sectionLabel(String t, AppColors c) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
    child: ManuscriptHeading(t, c),
  );

  Widget _settingsCard(AppColors c, {required List<Widget> children}) => ManuscriptFrame(
    isDark: widget.isDark,
    child: Container(
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border, width: 0.5), boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8, offset: const Offset(0, 2))]),
      child: Column(children: children),
    ),
  );

  Widget _actionRow(String label, IconData icon, AppColors c, Color iconColor, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: TextStyle(fontSize: 14, color: c.text, fontWeight: FontWeight.w600))),
        Icon(Icons.chevron_right, color: c.muted, size: 18),
      ]),
    ),
  );
}
