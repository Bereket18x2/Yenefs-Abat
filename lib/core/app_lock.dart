import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart' show constantTimeBytesEquality;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

enum LockMode { none, biometric, pin, password }

const _storage = FlutterSecureStorage();
const _lockKey = 'device_app_lock_v1';
final _configurationChanged = ValueNotifier<int>(0);

Future<String> _derive(List<String> input) async {
  final hash =
      await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 600000,
        bits: 256,
      ).deriveKey(
        secretKey: SecretKey(utf8.encode(input[0])),
        nonce: base64Decode(input[1]),
      );
  return base64Encode(await hash.extractBytes());
}

Future<Map<String, dynamic>> _read() async {
  final raw = await _storage.read(key: _lockKey);
  if (raw == null) return {'mode': 'none'};
  final data = jsonDecode(raw) as Map<String, dynamic>;
  LockMode.values.byName(data['mode'] as String);
  return data;
}

Future<bool> _deviceAuth() => LocalAuthentication().authenticate(
  localizedReason: 'Unlock Yenefs Abat · የነፍስ አባትን ይክፈቱ',
);

Future<void> configureAppLock(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final selection = await showDialog<LockMode>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('App lock · የመተግበሪያ ቁልፍ'),
        children: LockMode.values
            .map(
              (m) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, m),
                child: Text(
                  const [
                    'No additional lock',
                    'Face ID / Touch ID / fingerprint',
                    'App PIN',
                    'App password',
                  ][m.index],
                ),
              ),
            )
            .toList(),
      ),
    );
    if (selection == null || !context.mounted) return;
    final old = await _read();
    if (selection == LockMode.none && old['mode'] == 'none') return;
    if (selection == LockMode.biometric &&
        (await LocalAuthentication().getAvailableBiometrics()).isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Enroll biometrics in device settings first.'),
        ),
      );
      return;
    }
    // Device-owner authentication also provides recovery for a forgotten app credential.
    if (!await _deviceAuth() || !context.mounted) return;
    final data = <String, dynamic>{'mode': selection.name};
    if (selection == LockMode.pin || selection == LockMode.password) {
      final secret = await showDialog<String>(
        context: context,
        builder: (_) => _EnrollSecret(mode: selection),
      );
      if (secret == null) return;
      final random = Random.secure();
      final salt = base64Encode(List.generate(16, (_) => random.nextInt(256)));
      data['salt'] = salt;
      data['verifier'] = await compute(_derive, [secret, salt]);
    }
    await _storage.write(key: _lockKey, value: jsonEncode(data));
    _configurationChanged.value++;
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'App lock settings could not be changed. Check the device screen lock and try again.',
        ),
      ),
    );
  }
}

class _EnrollSecret extends StatefulWidget {
  final LockMode mode;
  const _EnrollSecret({required this.mode});
  @override
  State<_EnrollSecret> createState() => _EnrollSecretState();
}

class _EnrollSecretState extends State<_EnrollSecret> {
  String value = '', confirmation = '';
  @override
  Widget build(BuildContext context) {
    final pin = widget.mode == LockMode.pin;
    final valid = pin
        ? RegExp(r'^\d{6,12}$').hasMatch(value)
        : value.length >= 12;
    return AlertDialog(
      title: Text(pin ? 'Set app PIN' : 'Set app password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(pin ? 'Use 6–12 digits.' : 'Use at least 12 characters.'),
          for (final first in [true, false])
            TextField(
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              keyboardType: pin
                  ? TextInputType.number
                  : TextInputType.visiblePassword,
              decoration: InputDecoration(
                labelText: first ? 'New credential' : 'Confirm',
              ),
              onChanged: (v) => setState(() {
                if (first) {
                  value = v;
                } else {
                  confirmation = v;
                }
              }),
            ),
          const Text(
            'Your device screen lock can restore access if you forget this credential.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: valid && value == confirmation
              ? () => Navigator.pop(context, value)
              : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class AppLockGate extends StatefulWidget {
  final Widget child;
  final bool showSplash;
  const AppLockGate({super.key, required this.child, required this.showSplash});
  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  Map<String, dynamic>? config;
  bool locked = true, busy = false;
  String? error;
  final input = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _configurationChanged.addListener(_load);
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _read();
      if (mounted) {
        setState(() {
          config = data;
          locked = data['mode'] != 'none';
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          config = null;
          locked = true;
          error = 'Secure storage unavailable. Unlock your phone and retry.';
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        config?['mode'] != 'none') {
      input.clear();
      setState(() => locked = true);
    }
  }

  Future<void> _unlock(bool device) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = await _read();
      bool ok = false;
      if (device) {
        ok = await _deviceAuth();
      } else {
        final now = DateTime.now().millisecondsSinceEpoch;
        if ((data['retryAfter'] as int? ?? 0) > now) {
          setState(
            () =>
                error = 'Please wait before retrying, or use your device lock.',
          );
          return;
        }
        final verifier = await compute(_derive, [
          input.text,
          data['salt'] as String,
        ]);
        ok = constantTimeBytesEquality.equals(
          base64Decode(verifier),
          base64Decode(data['verifier'] as String),
        );
        if (!ok) {
          final attempts = min(10, (data['failures'] as int? ?? 0) + 1);
          data.addAll({
            'failures': attempts,
            'retryAfter': now + 1000 * (1 << attempts),
          });
          await _storage.write(key: _lockKey, value: jsonEncode(data));
        }
      }
      if (ok) {
        data.remove('failures');
        data.remove('retryAfter');
        await _storage.write(key: _lockKey, value: jsonEncode(data));
      }
      input.clear();
      if (mounted) {
        setState(() {
          locked = !ok;
          if (!ok) error = 'Could not unlock. Try again.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Unlock unavailable. Try again or use your device screen lock.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _configurationChanged.removeListener(_load);
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cover = locked && !widget.showSplash;
    final custom = config?['mode'] == 'pin' || config?['mode'] == 'password';
    return Stack(
      children: [
        ExcludeFocus(
          excluding: cover,
          child: Offstage(offstage: cover, child: widget.child),
        ),
        if (cover)
          Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_outline),
                      const Text('Unlock Yenefs Abat · የነፍስ አባት'),
                      if (custom)
                        TextField(
                          controller: input,
                          obscureText: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          keyboardType: config?['mode'] == 'pin'
                              ? TextInputType.number
                              : TextInputType.visiblePassword,
                          decoration: InputDecoration(
                            labelText: config?['mode'] == 'pin'
                                ? 'App PIN'
                                : 'App password',
                          ),
                        ),
                      if (error != null) Text(error!),
                      if (config == null && error == null || busy)
                        const CircularProgressIndicator()
                      else if (config == null)
                        TextButton(onPressed: _load, child: const Text('Retry'))
                      else ...[
                        FilledButton(
                          onPressed: () => _unlock(!custom),
                          child: const Text('Unlock'),
                        ),
                        if (custom)
                          TextButton(
                            onPressed: () => _unlock(true),
                            child: const Text('Use device screen lock'),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
