import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../data/piano.dart';

/// Small pool of low-latency players so notes and chords overlap naturally.
class PianoSound {
  PianoSound._();
  static final instance = PianoSound._();

  final _players = List.generate(6, (_) => AudioPlayer()..setPlayerMode(PlayerMode.lowLatency));
  var _next = 0;

  Future<void> play(int midi) async {
    final p = _players[_next];
    _next = (_next + 1) % _players.length;
    try {
      await p.stop();
      await p.play(AssetSource('audio/piano/n$midi.ogg'), volume: 0.9);
    } catch (e) {
      // Best effort: the app works without it.
      debugPrint('LockFeed: piano note failed: $e');
    }
  }
}

class PianoView extends StatefulWidget {
  const PianoView({super.key, required this.task, required this.onResult, this.locked = false, this.haptics = true});
  final PianoTask task;
  final ValueChanged<bool> onResult;
  final bool locked;
  final bool haptics;

  @override
  State<PianoView> createState() => _PianoViewState();
}

class _PianoViewState extends State<PianoView> {
  final Set<int> _chord = {};
  final List<int> _played = [];
  int? _lit;
  int? _pressed;
  bool _demo = false;
  bool _done = false;

  PianoTask get t => widget.task;

  @override
  void initState() {
    super.initState();
    if (t.mode == PianoMode.melody) Future.delayed(const Duration(milliseconds: 700), _playDemo);
    if (t.mode == PianoMode.ear) Future.delayed(const Duration(milliseconds: 500), () => PianoSound.instance.play(t.notes.first));
  }

  Future<void> _playDemo() async {
    if (!mounted || _demo) return;
    setState(() {
      _demo = true;
      _played.clear();
    });
    for (final n in t.notes) {
      if (!mounted) return;
      setState(() => _lit = n);
      PianoSound.instance.play(n);
      await Future.delayed(const Duration(milliseconds: 520));
      if (!mounted) return;
      setState(() => _lit = null);
      await Future.delayed(const Duration(milliseconds: 110));
    }
    if (mounted) setState(() => _demo = false);
  }

  void _finish(bool ok) {
    if (_done) return;
    _done = true;
    if (ok) {
      // A little reward: the target played back.
      for (var i = 0; i < t.notes.length && t.mode == PianoMode.chord; i++) {
        PianoSound.instance.play(t.notes[i]);
      }
    }
    widget.onResult(ok);
  }

  void _tap(int midi) {
    if (widget.locked || _done || _demo) return;
    PianoSound.instance.play(midi);
    if (widget.haptics) HapticFeedback.selectionClick();
    setState(() => _pressed = midi);
    Future.delayed(const Duration(milliseconds: 160), () {
      if (mounted && _pressed == midi) setState(() => _pressed = null);
    });
    switch (t.mode) {
      case PianoMode.note:
      case PianoMode.ear:
        Future.delayed(const Duration(milliseconds: 250), () => _finish(midi % 12 == t.notes.first % 12));
      case PianoMode.chord:
        setState(() => _chord.contains(midi) ? _chord.remove(midi) : (_chord.length < 4 ? _chord.add(midi) : null));
      case PianoMode.melody:
        setState(() => _played.add(midi));
        final i = _played.length - 1;
        if (_played[i] != t.notes[i]) {
          Future.delayed(const Duration(milliseconds: 250), () => _finish(false));
        } else if (_played.length == t.notes.length) {
          Future.delayed(const Duration(milliseconds: 350), () => _finish(true));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final reveal = widget.locked;
    final targets = t.mode == PianoMode.melody ? t.notes.toSet() : <int>{};
    bool isTarget(int m) =>
        reveal && (t.mode == PianoMode.melody ? targets.contains(m) : t.pitchClasses.contains(m % 12) && m < 72 + (t.mode == PianoMode.chord ? 12 : 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (t.mode == PianoMode.melody)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < t.notes.length; i++)
                  Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _played.length ? kYellow : lf.border,
                      border: Border.all(color: lf.ink, width: 1.4),
                    ),
                  ),
              ],
            ),
          ),
        SizedBox(
          height: 190,
          child: LayoutBuilder(builder: (context, c) {
            const whites = 14;
            final w = c.maxWidth / whites;
            final keys = <Widget>[];
            var wi = 0;
            final whiteMidis = <int>[];
            for (var m = kPianoLow; m <= kPianoHigh; m++) {
              if (!isBlackKey(m)) whiteMidis.add(m);
            }
            for (final m in whiteMidis) {
              keys.add(Positioned(left: wi * w, top: 0, width: w, height: 190, child: _key(m, false, isTarget(m))));
              wi++;
            }
            wi = 0;
            for (final m in whiteMidis) {
              if (m + 1 <= kPianoHigh && isBlackKey(m + 1)) {
                keys.add(Positioned(
                  left: (wi + 1) * w - w * 0.32,
                  top: 0,
                  width: w * 0.64,
                  height: 118,
                  child: _key(m + 1, true, isTarget(m + 1)),
                ));
              }
              wi++;
            }
            return ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: lf.ink, width: 2), borderRadius: BorderRadius.circular(12)),
                child: Stack(children: keys),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        if (!widget.locked && !_done) _controls(context),
      ],
    );
  }

  Widget _controls(BuildContext context) {
    switch (t.mode) {
      case PianoMode.chord:
        return FilledButton(
          onPressed: _chord.length == 3
              ? () => _finish(_chord.map((m) => m % 12).toSet().containsAll(t.pitchClasses) &&
                  t.pitchClasses.containsAll(_chord.map((m) => m % 12)))
              : null,
          child: Text(_chord.length == 3 ? 'Check chord' : 'Pick 3 keys (${_chord.length}/3)'),
        );
      case PianoMode.melody:
        return OutlinedButton.icon(
          onPressed: _demo ? null : _playDemo,
          icon: const Icon(Icons.replay_rounded, size: 18),
          label: Text(_demo ? 'Watch…' : 'Watch again'),
        );
      case PianoMode.ear:
        return OutlinedButton.icon(
          onPressed: () => PianoSound.instance.play(t.notes.first),
          icon: const Icon(Icons.volume_up_rounded, size: 18),
          label: const Text('Play the note again'),
        );
      case PianoMode.note:
        return const SizedBox.shrink();
    }
  }

  Widget _key(int m, bool black, bool target) {
    final lf = context.lf;
    final lit = _lit == m;
    final pressed = _pressed == m;
    final chosen = _chord.contains(m);
    Color fill;
    if (target) {
      fill = lf.success;
    } else if (lit) {
      fill = kYellow;
    } else if (chosen) {
      fill = black ? const Color(0xFFB8860B) : const Color(0xFFFCE39A);
    } else if (pressed) {
      fill = black ? const Color(0xFF4A4336) : const Color(0xFFEDE4CC);
    } else {
      fill = black ? const Color(0xFF1D1B17) : const Color(0xFFFFFDF7);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _tap(m),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: const Color(0xFF2A261F), width: black ? 1.2 : 0.8),
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(6)),
        ),
        alignment: Alignment.bottomCenter,
        padding: const EdgeInsets.only(bottom: 6),
        child: !black && m % 12 == 0
            ? Text('C${m ~/ 12 - 1}', style: const TextStyle(fontSize: 10, color: Color(0xFF6B6457), fontWeight: FontWeight.w700))
            : null,
      ),
    );
  }
}
