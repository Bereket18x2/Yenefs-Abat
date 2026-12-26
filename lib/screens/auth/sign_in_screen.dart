import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// SIGN IN SCREEN
// ═══════════════════════════════════════════════

// ═══════════════════════════════════════════════
// AUTH SCREENS
// ═══════════════════════════════════════════════

class SignInScreen extends StatefulWidget {
  final FutureOr<void> Function(UserProfile) onSaved;
  final Future<void> Function()? onContinueOffline;
  final bool isDark;
  const SignInScreen({super.key, required this.onSaved, required this.isDark, this.onContinueOffline});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  // 0 = login, 1 = register step1, 2 = verify
  int _step = 0;
  final _loginContactCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  bool _loginPassVisible = false;

  // Register fields
  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  String _gender = '';
  String _role = '';
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _passVisible = false;
  bool _confirmPassVisible = false;
  final _forgotContactCtrl = TextEditingController();

  // Verification
  final _verifyCtrl = TextEditingController();
  UserProfile? _pendingProfile;

  final List<Map<String, String>> _roles = [
    {'en': 'Memen (Believer)', 'am': 'ምዕመን'},
    {'en': 'Deacon', 'am': 'ዲያቆን'},
    {'en': 'Priest', 'am': 'ካህን'},
    {'en': 'Sunday School Student', 'am': 'የሰንበት ትምህርት ቤት ተማሪ'},
    {'en': 'Zemari (Singer)', 'am': 'ዘማሪ'},
    {'en': 'Mergeta (Scholar)', 'am': 'መርጌታ'},
    {'en': 'Teacher', 'am': 'አስተማሪ'},
  ];

  @override
  void dispose() {
    _loginContactCtrl.dispose(); _loginPassCtrl.dispose();
    _nameCtrl.dispose(); _contactCtrl.dispose(); _ageCtrl.dispose();
    _passCtrl.dispose(); _confirmPassCtrl.dispose(); _verifyCtrl.dispose();
    super.dispose();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)), backgroundColor: AppColors(widget.isDark).red,
      duration: const Duration(seconds: 3),
    ));
  }

  bool _loading = false;

  Future<void> _tryLogin() async {
    final email = _loginContactCtrl.text.trim();
    final pass = _loginPassCtrl.text;

    if (email.isEmpty) { _showError('Please enter your email'); return; }
    if (!email.contains('@')) { _showError('Please sign in with your email address'); return; }
    if (pass.isEmpty) { _showError('Please enter your password'); return; }

    setState(() => _loading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
      final user = cred.user!;
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = doc.data() ?? {};
      if (!user.emailVerified) {
        // Block access until verified — resend link and route to verify screen
        await user.sendEmailVerification();
        _pendingProfile = UserProfile(
          name: data['name'] ?? '', contact: user.email ?? email,
          age: data['age'] ?? 0, gender: data['gender'] ?? '',
          role: data['role'] ?? '', verified: false,
        );
        _contactCtrl.text = user.email ?? email;
        if (!mounted) return;
        setState(() { _loading = false; _step = 2; });
        _showError('Please verify your email first. We sent you a new link.');
        return;
      }
      final profile = UserProfile(
        name: data['name'] ?? '',
        contact: user.email ?? email,
        age: data['age'] ?? 0,
        gender: data['gender'] ?? '',
        role: data['role'] ?? '',
        verified: true,
      );
      if (!mounted) return;
      await widget.onSaved(profile);
      if (mounted) setState(() => _loading = false);
    } on FirebaseAuthException catch (e) {
      setState(() => _loading = false);
      String msg;
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential': msg = 'Incorrect email or password. Tap "Forgot password?" to reset.'; break;
        case 'invalid-email': msg = 'That email address is not valid.'; break;
        case 'user-disabled': msg = 'This account has been disabled.'; break;
        case 'too-many-requests': msg = 'Too many attempts. Please wait a moment and try again.'; break;
        case 'network-request-failed': msg = 'No internet connection. Please check your network.'; break;
        default: msg = 'Sign in failed: ${e.message ?? e.code}';
      }
      _showError(msg);
    } catch (e) {
      setState(() => _loading = false);
      _showError('Something went wrong. Please try again.');
    }
  }

  void _goToRegister() {
    setState(() => _step = 1);
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  bool _isValidPhone(String phone) {
    final phoneRegex = RegExp(r'^\+?[0-9]{7,15}$');
    return phoneRegex.hasMatch(phone.replaceAll(' ', '').replaceAll('-', ''));
  }

  bool _isValidContact(String contact) {
    return _isValidEmail(contact) || _isValidPhone(contact);
  }

  Future<void> _submitRegister() async {
    final name = _nameCtrl.text.trim();
    final contact = _contactCtrl.text.trim();
    final age = _ageCtrl.text.trim();
    final pass = _passCtrl.text;
    final confirm = _confirmPassCtrl.text;

    if (name.isEmpty) { _showError('Please enter your full name'); return; }
    if (name.length < 2 || name.length > 80) { _showError('Name must be 2–80 characters'); return; }
    if (contact.isEmpty) { _showError('Please enter your phone number or email'); return; }
    if (!_isValidContact(contact)) {
      if (contact.contains('@')) {
        _showError('Invalid email format. Example: name@gmail.com');
      } else {
        _showError('Invalid phone number. Use format: +251912345678 or 0912345678');
      }
      return;
    }
    if (age.isNotEmpty && (int.tryParse(age) == null || int.parse(age) < 5 || int.parse(age) > 120)) {
      _showError('Please enter a valid age (5-120)'); return;
    }
    if (_gender.isEmpty) { _showError('Please select your gender'); return; }
    if (_role.isEmpty) { _showError('Please select your church role'); return; }
    if (pass.isEmpty) { _showError('Please enter a password'); return; }
    if (pass.length < 6) { _showError('Password must be at least 6 characters'); return; }
    if (!RegExp(r'[A-Za-z]').hasMatch(pass) || !RegExp(r'[0-9]').hasMatch(pass)) {
      _showError('Password must contain letters and numbers'); return;
    }
    if (confirm.isEmpty) { _showError('Please confirm your password'); return; }
    if (pass != confirm) { _showError('Passwords do not match. Please re-enter'); return; }

    if (!contact.contains('@')) {
      _showError('Please register with an email address so we can secure and recover your account.');
      return;
    }

    setState(() => _loading = true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: contact, password: pass);
      final user = cred.user!;
      // Save profile in Firestore
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': name,
        'contact': user.email!,
        'age': int.tryParse(age) ?? 0,
        'gender': _gender,
        'role': _role,
        'createdAt': FieldValue.serverTimestamp(),
        // Mirrors of the local (SharedPreferences) streak state, kept in
        // sync so Family Mode can show every member's streak without each
        // member needing to be online at the same time. See
        // dualWriteStreakToFirestore().
        'currentStreak': 0,
        'longestStreak': 0,
        'lastCheckInDate': '',
        'familyId': null,
      });
      // Send Firebase's official verification LINK (from Google servers — less Spam)
      await user.sendEmailVerification();
      _pendingProfile = UserProfile(
        name: name, contact: contact, age: int.tryParse(age) ?? 0,
        gender: _gender, role: _role, verified: false,
      );
      if (!mounted) return;
      setState(() { _loading = false; _step = 2; });
    } on FirebaseAuthException catch (e) {
      setState(() => _loading = false);
      String msg;
      switch (e.code) {
        case 'email-already-in-use': msg = 'An account with this email already exists. Please sign in or reset your password.'; break;
        case 'invalid-email': msg = 'That email address is not valid.'; break;
        case 'weak-password': msg = 'Password is too weak. Use at least 6 characters.'; break;
        case 'network-request-failed': msg = 'No internet connection. Please check your network.'; break;
        default: msg = 'Registration failed: ${e.message ?? e.code}';
      }
      _showError(msg);
    } catch (e) {
      setState(() => _loading = false);
      _showError('Something went wrong. Please try again.');
    }
  }

  Future<void> _submitVerify() async {
    // Firebase-link flow: reload user, check emailVerified
    setState(() => _loading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      await user?.reload();
      final fresh = FirebaseAuth.instance.currentUser;
      if (!mounted) return;
      if (fresh != null && fresh.emailVerified) {
        await fresh.getIdToken(true);
        if (!mounted) return;
        final p = _pendingProfile ?? UserProfile(
          name: '', contact: fresh.email ?? '', age: 0, gender: '', role: '', verified: true);
        await widget.onSaved(UserProfile(
          name: p.name, contact: p.contact, age: p.age,
          gender: p.gender, role: p.role, verified: true));
      } else {
        setState(() => _loading = false);
        _showError('Not verified yet. Open the link in your email (check Spam), then tap this again.');
      }
    } catch (_) {
      setState(() => _loading = false);
      _showError('Something went wrong. Please try again.');
    }
  }

  Future<void> _resendCode() async {
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Verification email sent again. Check your inbox and Spam.'),
        duration: Duration(seconds: 4)));
    } catch (_) {
      setState(() => _loading = false);
      _showError('Could not resend. Please wait a moment and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return Scaffold(
      backgroundColor: c.bg,
      body: ParchmentBackground(isDark: widget.isDark, child: SafeArea(
        child: Center(child: ConstrainedBox(
          // Comfortable form width on tablets / landscape.
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: AutofillGroup(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (widget.onContinueOffline != null) Align(alignment: Alignment.centerLeft,
                child: TextButton.icon(icon: const Icon(Icons.arrow_back), label: const Text('Continue offline · ይመለሱ'),
                  onPressed: _loading ? null : () async {
                    setState(() => _loading = true);
                    try { await widget.onContinueOffline!(); }
                    finally { if (mounted) setState(() => _loading = false); }
                  })),
              Center(child: Column(children: [
                Container(
                  width: 96, height: 96,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.gold, width: 1.6),
                    boxShadow: [BoxShadow(color: c.gold.withAlpha(70), blurRadius: 22, spreadRadius: 2)],
                  ),
                  child: ClipOval(child: Image.asset('assets/images/logo.png', fit: BoxFit.cover, semanticLabel: 'Yenefs Abat logo')),
                ),
                const SizedBox(height: 14),
                Text('የነፍስ አባት', style: TextStyle(fontSize: 26, color: c.text, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('YENEFS ABAT', style: TextStyle(fontSize: 12, color: c.goldText, letterSpacing: 5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                ManuscriptRule(isDark: widget.isDark, width: 110),
              ])),
              const SizedBox(height: 22),
              DeletionStatusBanner(isDark: widget.isDark),
              SectionCard(
                isDark: widget.isDark,
                framed: true,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: switch (_step) {
                        1 => _buildRegister(c),
                        2 => _buildVerify(c),
                        3 => _buildForgot(c),
                        _ => _buildLogin(c),
                      },
                    ),
                  ),
                ),
              ),
            ])),
          ),
        )),
      )),
    );
  }

  Future<void> _submitForgotContact() async {
    final contact = _forgotContactCtrl.text.trim();
    if (contact.isEmpty) { _showError('Please enter your email'); return; }
    if (!contact.contains('@')) { _showError('Enter the email you registered with.'); return; }
    setState(() => _loading = true);
    try {
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: contact);
      } on FirebaseAuthException catch (e) {
        if (e.code != 'user-not-found') rethrow;
      }
      if (!mounted) return;
      setState(() => _loading = false);
      showDialog(context: context, builder: (ctx) {
        final cc = AppColors(widget.isDark);
        return AlertDialog(
          backgroundColor: cc.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Check Your Email 📬', style: TextStyle(color: cc.goldText, fontWeight: FontWeight.w800)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('If an account exists, a reset link will be sent to:', style: TextStyle(color: cc.muted, fontSize: 13), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(contact, style: TextStyle(color: cc.text, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text('Open the link in your email to set a new password, then come back and sign in. Check Spam too.', style: TextStyle(color: cc.muted, fontSize: 11, fontStyle: FontStyle.italic), textAlign: TextAlign.center),
          ]),
          actions: [
            GestureDetector(
              onTap: () { Navigator.pop(ctx); setState(() => _step = 0); _loginContactCtrl.text = contact; },
              child: Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                decoration: BoxDecoration(color: cc.gold, borderRadius: BorderRadius.circular(10)),
                child: Text('Back to Sign In', style: TextStyle(color: AppColors(widget.isDark).onGold, fontWeight: FontWeight.w700))),
            ),
          ],
        );
      });
    } on FirebaseAuthException {
      setState(() => _loading = false);
      _showError('Could not send the reset email. Please try again later.');
    } catch (e) {
      setState(() => _loading = false);
      _showError('Something went wrong. Please try again.');
    }
  }

  Widget _buildLogin(AppColors c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Center(child: Text('Welcome Back', style: TextStyle(fontSize: 20, color: c.text, fontWeight: FontWeight.w800))),
    const SizedBox(height: 4),
    Center(child: Text('Sign in to your account', style: TextStyle(fontSize: 13, color: c.muted))),
    const SizedBox(height: 24),
    _label('Email', 'ኢሜል', c),
    const SizedBox(height: 8),
    _inputField('name@example.com', _loginContactCtrl, c, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
    const SizedBox(height: 16),
    _label('Password', 'የይለፍ ቃል', c),
    const SizedBox(height: 8),
    _passwordField('Enter your password', _loginPassCtrl, _loginPassVisible, (v) => setState(() => _loginPassVisible = v), c),
    const SizedBox(height: 28),
    _goldBtn('SIGN IN', () => _tryLogin(), c, loading: _loading),
    const SizedBox(height: 12),
    Center(child: GestureDetector(
      onTap: () { _forgotContactCtrl.text = _loginContactCtrl.text; setState(() => _step = 3); },
      child: Text('Forgot password?', style: TextStyle(color: c.goldText, fontSize: 13, fontWeight: FontWeight.w700)),
    )),
    const SizedBox(height: 12),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text("Don't have an account? ", style: TextStyle(color: c.muted, fontSize: 13)),
      GestureDetector(onTap: _goToRegister, child: Text('Register', style: TextStyle(color: c.goldText, fontSize: 13, fontWeight: FontWeight.w700))),
    ]),
    const SizedBox(height: 24),
  ]);

  Widget _buildRegister(AppColors c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      GestureDetector(onTap: () => setState(() => _step = 0), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
      const SizedBox(width: 8),
      Text('Create Account', style: TextStyle(fontSize: 20, color: c.text, fontWeight: FontWeight.w800)),
    ]),
    const SizedBox(height: 4),
    Text('Fill in your details to register', style: TextStyle(fontSize: 13, color: c.muted)),
    const SizedBox(height: 20),
    _label('Full Name *', 'ሙሉ ስም', c), const SizedBox(height: 8),
    _inputField('Enter your full name', _nameCtrl, c, autofill: const [AutofillHints.name], capitalize: true),
    const SizedBox(height: 14),
    _label('Email *', 'ኢሜል', c), const SizedBox(height: 8),
    _inputField('name@example.com — used to verify & recover your account', _contactCtrl, c, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
    const SizedBox(height: 14),
    _label('Age', 'እድሜ', c), const SizedBox(height: 8),
    _inputField('Your age', _ageCtrl, c, isNumber: true),
    const SizedBox(height: 14),
    _label('Gender *', 'ጾታ', c), const SizedBox(height: 8),
    Row(children: ['Male', 'Female'].map((g) => Expanded(child: Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _gender = g),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: _gender == g ? c.gold : c.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: _gender == g ? c.gold : c.border, width: 0.5)),
          child: Center(child: Text(g, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _gender == g ? (AppColors(widget.isDark).onGold) : c.text))),
        ),
      ),
    ))).toList()),
    const SizedBox(height: 14),
    _label('Church Role *', 'በቤተክርስቲያን ያለዎት ሚና', c), const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 8, children: _roles.map((r) => GestureDetector(
      onTap: () => setState(() => _role = r['en']!),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: _role == r['en'] ? c.gold : c.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: _role == r['en'] ? c.gold : c.border, width: 0.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(r['am']!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _role == r['en'] ? (AppColors(widget.isDark).onGold) : c.text)),
          Text(r['en']!, style: TextStyle(fontSize: 10, color: _role == r['en'] ? (AppColors(widget.isDark).onGold).withAlpha(180) : c.muted)),
        ]),
      ),
    )).toList()),
    const SizedBox(height: 14),
    _label('Password *', 'የይለፍ ቃል', c), const SizedBox(height: 8),
    _passwordField('At least 6 characters', _passCtrl, _passVisible, (v) => setState(() => _passVisible = v), c),
    const SizedBox(height: 14),
    _label('Confirm Password *', 'ይለፍ ቃል አረጋግጥ', c), const SizedBox(height: 8),
    _passwordField('Re-enter your password', _confirmPassCtrl, _confirmPassVisible, (v) => setState(() => _confirmPassVisible = v), c),
    const SizedBox(height: 28),
    _goldBtn('REGISTER & VERIFY', _submitRegister, c, loading: _loading),
    const SizedBox(height: 16),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('Already have an account? ', style: TextStyle(color: c.muted, fontSize: 13)),
      GestureDetector(onTap: () => setState(() => _step = 0), child: Text('Sign In', style: TextStyle(color: c.goldText, fontSize: 13, fontWeight: FontWeight.w700))),
    ]),
    const SizedBox(height: 24),
  ]);

  Widget _buildVerify(AppColors c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Center(child: Column(children: [
      Container(width: 74, height: 74, decoration: BoxDecoration(color: c.goldBg, shape: BoxShape.circle, border: Border.all(color: c.gold, width: 2)),
        child: Center(child: Icon(Icons.mark_email_read_outlined, color: c.gold, size: 38))),
      const SizedBox(height: 16),
      Text('Verify Your Email', style: TextStyle(fontSize: 20, color: c.text, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text('We sent a verification link to', style: TextStyle(fontSize: 13, color: c.muted)),
      const SizedBox(height: 4),
      Text(_contactCtrl.text.trim(), style: TextStyle(fontSize: 14, color: c.goldText, fontWeight: FontWeight.w700)),
    ])),
    const SizedBox(height: 24),
    Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _stepRow('1', 'Open your email inbox', c),
        const SizedBox(height: 10),
        _stepRow('2', 'Tap the verification link from Yenefs Abat', c),
        const SizedBox(height: 10),
        _stepRow('3', 'Come back here and tap the button below', c),
        const SizedBox(height: 8),
        Text('Tip: check your Spam folder too, and mark it "Not Spam".',
          style: TextStyle(fontSize: 11, color: c.muted, fontStyle: FontStyle.italic)),
      ]),
    ),
    const SizedBox(height: 24),
    _goldBtn("I'VE VERIFIED — CONTINUE", _submitVerify, c, loading: _loading),
    const SizedBox(height: 14),
    Center(child: GestureDetector(
      onTap: _resendCode,
      child: Text('Didn\'t get it? Resend email', style: TextStyle(color: c.goldText, fontSize: 13, fontWeight: FontWeight.w700)),
    )),
    const SizedBox(height: 10),
    Center(child: GestureDetector(
      onTap: () => setState(() => _step = 0),
      child: Text('Back to Sign In', style: TextStyle(color: c.muted, fontSize: 13)),
    )),
    const SizedBox(height: 24),
  ]);

  Widget _stepRow(String n, String text, AppColors c) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: 22, height: 22, decoration: BoxDecoration(color: c.gold, shape: BoxShape.circle),
      child: Center(child: Text(n, style: TextStyle(color: AppColors(widget.isDark).onGold, fontSize: 12, fontWeight: FontWeight.w800)))),
    const SizedBox(width: 10),
    Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: c.text, height: 1.4))),
  ]);

  Widget _buildForgot(AppColors c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      GestureDetector(onTap: () => setState(() => _step = 0), child: Icon(Icons.arrow_back_ios, color: c.gold, size: 20)),
      const SizedBox(width: 8),
      Text('Forgot Password', style: TextStyle(fontSize: 20, color: c.text, fontWeight: FontWeight.w800)),
    ]),
    const SizedBox(height: 4),
    Text('የይለፍ ቃል ረሱ? — Enter the email you registered with and we will send you a link to set a new password.', style: TextStyle(fontSize: 13, color: c.muted, height: 1.5)),
    const SizedBox(height: 20),
    _label('Email', 'ኢሜል', c),
    const SizedBox(height: 8),
    _inputField('name@example.com', _forgotContactCtrl, c, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
    const SizedBox(height: 28),
    _goldBtn('SEND RESET LINK', () => _submitForgotContact(), c, loading: _loading),
    const SizedBox(height: 24),
  ]);

  Widget _label(String en, String am, AppColors c) => Row(children: [
    Text(en, style: TextStyle(fontSize: 12, color: c.text, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
    const SizedBox(width: 8),
    Text(am, style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
  ]);

  Widget _inputField(String hint, TextEditingController ctrl, AppColors c, {
    bool isNumber = false,
    TextInputType? keyboard,
    Iterable<String>? autofill,
    bool capitalize = false,
  }) => TextField(
    controller: ctrl,
    keyboardType: keyboard ?? (isNumber ? TextInputType.number : TextInputType.text),
    autofillHints: autofill,
    textCapitalization: capitalize ? TextCapitalization.words : TextCapitalization.none,
    autocorrect: keyboard != TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    style: TextStyle(color: c.text, fontSize: 15),
    decoration: InputDecoration(hintText: hint, fillColor: c.bg),
  );

  Widget _passwordField(String hint, TextEditingController ctrl, bool visible, Function(bool) onToggle, AppColors c) => TextField(
    controller: ctrl, obscureText: !visible,
    autofillHints: const [AutofillHints.password],
    enableSuggestions: false,
    autocorrect: false,
    style: TextStyle(color: c.text, fontSize: 15),
    decoration: InputDecoration(
      hintText: hint,
      fillColor: c.bg,
      suffixIcon: IconButton(
        tooltip: visible ? 'Hide password' : 'Show password',
        onPressed: () => onToggle(!visible),
        icon: Icon(visibilityIcon(visible), color: c.muted, size: 20),
      ),
    ),
  );

  // Kept as a thin wrapper so the auth flows above stay unchanged.
  Widget _goldBtn(String label, VoidCallback onTap, AppColors c, {bool loading = false}) =>
      PrimaryButton(label: label, onPressed: onTap, isDark: widget.isDark, loading: loading);
}
