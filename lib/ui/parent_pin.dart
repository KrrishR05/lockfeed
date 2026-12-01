import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/native.dart';
import '../app/scope.dart';
import '../app/theme.dart';
import '../data/store.dart';
import '../pro/pro.dart' show fmtDay;

const kPinLength = 4;

/// One right PIN covers the next few minutes, so a parent isn't asked on every screen.
DateTime _okUntil = DateTime(2000);

/// True when there is no PIN, it was entered in the last few minutes, or the parent enters it now.
/// [always]: actions that weaken the lock (pause, unlock, change locked apps, remove the PIN) ask every time,
/// so a child who picks up the phone right after the parent can't use the few-minute window.
Future<bool> askPin(BuildContext context, {String? reason, bool always = false, Store? store}) async {
  return _askPin(context, store ?? context.store, reason: reason, always: always);
}

/// The quiz screen runs without the app's scope, so it passes its store.
Future<bool> _askPin(BuildContext context, Store store, {String? reason, bool always = false}) async {
  if (!store.hasPin || (!always && DateTime.now().isBefore(_okUntil))) return true;
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => _PinScreen(store: store, reason: reason)),
  );
  if (ok == true) {
    _okUntil = DateTime.now().add(const Duration(minutes: 2));
    await cancelPinReset(store);
  }
  return ok == true;
}

/// The right PIN proves a parent is here: drop any pending "lost PIN" reset.
Future<void> cancelPinReset(Store store) async {
  if (store.pinResetAt == 0) return;
  await store.setPinResetAt(0);
  await Native.setPinResetAt(0);
}

/// Lost both the PIN and the recovery code: the PIN goes away after 48 hours, announced right away
/// so a parent always sees it (a child can't quietly remove it). The right PIN cancels it.
Future<void> startPinReset(BuildContext context, Store store) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Lost the PIN and the code?'),
      content: const Text('The parent PIN will be removed in 48 hours. A notification shows this right away, '
          'and entering the right PIN before then cancels it.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Start 48-hour reset')),
      ],
    ),
  );
  if (go != true) return;
  final at = DateTime.now().add(const Duration(hours: 48));
  await store.setPinResetAt(at.millisecondsSinceEpoch);
  await Native.setPinResetAt(at.millisecondsSinceEpoch);
  await Native.notify('Parent PIN reset requested',
      'The LockFeed parent PIN will be removed on ${fmtDay(at)}. Enter the PIN in LockFeed Settings to cancel.');
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('The PIN will be removed on ${fmtDay(at)} unless the right PIN is entered.')));
  }
}

/// Settings → Parent PIN: set it up, or turn it off (needs the PIN).
Future<void> openParentPin(BuildContext context) async {
  final store = context.store;
  if (store.hasPin) {
    if (!await askPin(context, reason: 'Enter the parent PIN to turn it off', always: true)) return;
    if (!context.mounted) return;
    final off = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Turn off the parent PIN?'),
        content: const Text('Settings, locked apps and Android Settings will open without it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep it')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Turn off')),
        ],
      ),
    );
    if (off == true) {
      await store.setPin(null);
      await Native.setPinGuard(false);
    }
    return;
  }
  final pin = await Navigator.of(context).push<String>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => const _SetPinScreen()),
  );
  if (pin == null || !context.mounted) return;
  final code = _recoveryCode();
  await store.setPin(pin, recovery: code);
  await Native.setPinGuard(true);
  _okUntil = DateTime.now().add(const Duration(minutes: 2));
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (c) => AlertDialog(
      title: const Text('Parent PIN is on'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Write down this recovery code. It is the only way back in if you forget the PIN.'),
          const SizedBox(height: 14),
          Center(
            child: SelectableText(code,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 3)),
          ),
          const SizedBox(height: 14),
          Text(
            'Now the PIN is needed to open LockFeed settings, unlock or pause apps, and to open Android '
            'Settings or uninstall apps, so LockFeed can’t be switched off without you.',
            style: TextStyle(color: c.lf.muted, fontSize: 13, height: 1.4),
          ),
        ],
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('I wrote it down'))],
    ),
  );
}

/// 8 characters without look-alikes (no 0/O, 1/I).
String _recoveryCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = Random.secure();
  return List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
}

class _PinScreen extends StatelessWidget {
  const _PinScreen({required this.store, this.reason});
  final Store store;
  final String? reason;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: PinPad(
          title: 'Parent PIN',
          subtitle: reason ?? 'A parent needs to enter the PIN',
          check: store.checkPin,
          onDone: (ok) => Navigator.pop(context, ok),
          onForgot: () async {
            final ok = await askRecovery(context, store);
            if (ok && context.mounted) Navigator.pop(context, true);
          },
        ),
      );
}

/// "Forgot PIN": the recovery code turns the PIN off.
Future<bool> askRecovery(BuildContext context, Store store) async {
  final ctl = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Forgot the PIN?'),
      content: TextField(
        controller: ctl,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(labelText: 'Recovery code'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, null), child: const Text('I lost the code')),
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(c, store.checkPinRecovery(ctl.text)), child: const Text('Remove PIN')),
      ],
    ),
  );
  if (ok == null && context.mounted) {
    await startPinReset(context, store);
    return false;
  }
  if (ok == true) {
    await store.setPin(null);
    await Native.setPinGuard(false);
    return true;
  }
  if (ok == false && ctl.text.isNotEmpty && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That code doesn’t match.')));
  }
  return false;
}

class _SetPinScreen extends StatefulWidget {
  const _SetPinScreen();

  @override
  State<_SetPinScreen> createState() => _SetPinScreenState();
}

class _SetPinScreenState extends State<_SetPinScreen> {
  String? _first;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: PinPad(
          key: ValueKey(_first),
          title: _first == null ? 'Choose a parent PIN' : 'Enter it again',
          subtitle: _first == null ? '$kPinLength digits your child doesn’t know' : 'To make sure it’s right',
          check: (pin) => _first == null || pin == _first,
          onDone: (_) {},
          onEntered: (pin) {
            if (_first == null) {
              setState(() => _first = pin);
            } else if (pin == _first) {
              Navigator.pop(context, pin);
            }
          },
        ),
      );
}

/// A number pad with [kPinLength] dots. [check] decides if a full PIN is right; [onDone] gets the
/// result (wrong PINs shake and clear). After 5 wrong tries it waits 30 seconds.
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.title,
    required this.subtitle,
    required this.check,
    required this.onDone,
    this.onEntered,
    this.onForgot,
  });

  final String title;
  final String subtitle;
  final bool Function(String pin) check;
  final void Function(bool ok) onDone;

  /// Called with every complete PIN before checking (used when choosing a PIN).
  final void Function(String pin)? onEntered;
  final VoidCallback? onForgot;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';
  bool _wrong = false;
  int _misses = 0;
  DateTime _waitUntil = DateTime(2000);

  bool get _waiting => DateTime.now().isBefore(_waitUntil);

  void _tap(String d) {
    if (_waiting || _pin.length >= kPinLength) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += d;
      _wrong = false;
    });
    if (_pin.length < kPinLength) return;
    final pin = _pin;
    widget.onEntered?.call(pin);
    if (widget.check(pin)) {
      if (widget.onEntered == null) widget.onDone(true);
      return;
    }
    HapticFeedback.heavyImpact();
    _misses++;
    setState(() {
      _pin = '';
      _wrong = true;
      if (_misses % 5 == 0) {
        _waitUntil = DateTime.now().add(const Duration(seconds: 30));
        Future.delayed(const Duration(seconds: 30), () {
          if (mounted) setState(() {});
        });
      }
    });
  }

  void _back() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    Widget key(String label, {VoidCallback? onTap, IconData? icon}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: AspectRatio(
              aspectRatio: 1.6,
              child: TextButton(
                onPressed: onTap,
                style: TextButton.styleFrom(
                  backgroundColor: icon == null && label.isNotEmpty ? lf.card : Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: icon != null
                    ? Icon(icon, color: lf.text)
                    : Text(label, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: lf.text)),
              ),
            ),
          ),
        );
    Widget row(List<String> ds) => Row(children: [for (final d in ds) key(d, onTap: () => _tap(d))]);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Icon(Icons.shield_outlined, size: 48, color: lf.text),
            const SizedBox(height: 10),
            Text(widget.title, style: context.tt.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              _waiting
                  ? 'Too many tries. Wait 30 seconds.'
                  : _wrong
                      ? 'That’s not it. Try again.'
                      : widget.subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: _wrong || _waiting ? lf.danger : lf.muted),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < kPinLength; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    margin: const EdgeInsets.symmetric(horizontal: 9),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _pin.length ? lf.text : Colors.transparent,
                      border: Border.all(color: _wrong ? lf.danger : lf.text, width: 2),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            row(['1', '2', '3']),
            row(['4', '5', '6']),
            row(['7', '8', '9']),
            Row(children: [
              key(''),
              key('0', onTap: () => _tap('0')),
              key('', icon: Icons.backspace_outlined, onTap: _back),
            ]),
            if (widget.onForgot != null)
              TextButton(onPressed: widget.onForgot, child: Text('Forgot PIN?', style: TextStyle(color: lf.muted))),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
