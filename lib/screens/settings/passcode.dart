import 'package:flutter/material.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'settings_common.dart';

// Demo passcode: kept unencrypted in local state as a `passcode=NNNN` flag.
String? passcodeOf(AppStore store) => store.toggles.keys
    .where((k) => k.startsWith('passcode='))
    .map((k) => k.substring(9))
    .firstOrNull;

bool passcodeEnabled(AppStore store) => passcodeOf(store) != null;

void clearPasscode(AppStore store) {
  store.toggles.removeWhere((k, _) => k.startsWith('passcode='));
  store.setToggle('passcode.enabled', false); // persist and notify
}

/// Four digit keypad. [onDone] returns an error message to retry, or null.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.title, required this.onDone, this.footer});
  final String title;
  final String? Function(String pin) onDone;
  final Widget? footer;
  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  String? _error;

  void _key(String d) {
    setState(() {
      _error = null;
      if (d == '<') {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
        return;
      }
      _pin += d;
    });
    if (_pin.length < 4) return;
    final pin = _pin;
    final error = widget.onDone(pin);
    if (!mounted) return;
    setState(() {
      _pin = '';
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tg;
    Widget key(String d) => SizedBox(
          width: 88,
          height: 72,
          child: d.isEmpty
              ? null
              : TextButton(
                  onPressed: () => _key(d),
                  style: TextButton.styleFrom(shape: const CircleBorder(), foregroundColor: c.text),
                  child: d == '<'
                      ? const Icon(Icons.backspace_outlined, semanticLabel: 'Delete digit')
                      : Text(d, style: const TextStyle(fontSize: 28)),
                ),
        );
    return Center(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock, size: 48, color: c.accent),
          const SizedBox(height: 14),
          Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
          const SizedBox(height: 18),
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 4; i++)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _pin.length ? c.accent : Colors.transparent,
                  border: Border.all(color: c.accent, width: 1.5),
                ),
              ),
          ]),
          SizedBox(
            height: 32,
            child: Center(child: Text(_error ?? '', style: TextStyle(color: c.destructive))),
          ),
          for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['', '0', '<']])
            Row(mainAxisSize: MainAxisSize.min, children: [for (final d in row) key(d)]),
          if (widget.footer != null) ...[const SizedBox(height: 16), widget.footer!],
        ]),
      ),
    );
  }
}

/// Full-screen lock. Back is disabled; it closes only on the right passcode.
class PasscodeLockScreen extends StatefulWidget {
  const PasscodeLockScreen({super.key});
  @override
  State<PasscodeLockScreen> createState() => _PasscodeLockScreenState();
}

class _PasscodeLockScreenState extends State<PasscodeLockScreen> {
  bool _unlocked = false;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return PopScope(
      canPop: _unlocked,
      child: Scaffold(
        body: SafeArea(
          child: PinPad(
            title: 'Enter your passcode',
            onDone: (pin) {
              if (pin != passcodeOf(store)) return 'Wrong passcode';
              setState(() => _unlocked = true);
              final navigator = Navigator.of(context);
              WidgetsBinding.instance.addPostFrameCallback((_) => navigator.pop());
              return null;
            },
            footer: TextButton(
              onPressed: () async {
                if (await confirm(context,
                    title: 'Forgot passcode?',
                    message: 'Logging out removes the passcode and resets all local data.',
                    action: 'Log Out')) {
                  store.signOut();
                }
              },
              child: const Text('Forgot passcode?'),
            ),
          ),
        ),
      ),
    );
  }
}

/// Walks through choosing a new passcode.
Future<void> setUpPasscode(BuildContext context) => push(context, const _PasscodeSetupScreen());

class _PasscodeSetupScreen extends StatefulWidget {
  const _PasscodeSetupScreen();
  @override
  State<_PasscodeSetupScreen> createState() => _PasscodeSetupScreenState();
}

class _PasscodeSetupScreenState extends State<_PasscodeSetupScreen> {
  String? _first;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Set Passcode')),
        body: PinPad(
          title: _first == null ? 'Enter a new passcode' : 'Re-enter your passcode',
          onDone: (pin) {
            if (_first == null) {
              setState(() => _first = pin);
              return null;
            }
            if (pin != _first) {
              setState(() => _first = null);
              return 'Passcodes did not match';
            }
            final store = context.store;
            store.toggles.removeWhere((k, _) => k.startsWith('passcode='));
            store.setToggle('passcode=$pin', true);
            Navigator.pop(context);
            return null;
          },
        ),
      );
}

class PasscodeSettingsScreen extends StatelessWidget {
  const PasscodeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final on = passcodeEnabled(store);
    return SettingsPage(title: 'Passcode Lock', children: [
      SwitchRow(
        title: 'Passcode Lock',
        value: on,
        onChanged: (v) => v ? push(context, const _PasscodeSetupScreen()) : clearPasscode(store),
      ),
      if (on) ...[
        SettingsRow(title: 'Change passcode', onTap: () => push(context, const _PasscodeSetupScreen())),
        SettingsRow(
          title: 'Lock now',
          color: context.tg.accent,
          onTap: () => push(context, const PasscodeLockScreen()),
        ),
      ],
      const SectionGap(note: 'Demo passcode: it is stored unencrypted on this device. Do not reuse a real PIN.'),
    ]);
  }
}
