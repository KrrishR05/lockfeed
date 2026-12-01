import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../data/match.dart';

/// Tap a word on the left, then its meaning on the right. Two wrong matches = a miss.
class MatchView extends StatefulWidget {
  const MatchView({super.key, required this.task, required this.onResult, this.locked = false, this.haptics = true});
  final MatchTask task;
  final ValueChanged<bool> onResult;
  final bool locked;
  final bool haptics;

  @override
  State<MatchView> createState() => _MatchViewState();
}

class _MatchViewState extends State<MatchView> {
  final Set<int> _done = {};
  int? _left;
  int? _wrongL, _wrongR;
  int _mistakes = 0;
  bool _finished = false;

  void _tapLeft(int i) {
    if (widget.locked || _finished || _done.contains(i)) return;
    setState(() => _left = _left == i ? null : i);
  }

  void _tapRight(int i) {
    final l = _left;
    if (widget.locked || _finished || l == null || _done.contains(i)) return;
    if (l == i) {
      setState(() {
        _done.add(i);
        _left = null;
      });
      if (widget.haptics) HapticFeedback.lightImpact();
      if (_done.length == widget.task.pairs.length) {
        _finished = true;
        widget.onResult(_mistakes <= 1);
      }
      return;
    }
    _mistakes++;
    if (widget.haptics) HapticFeedback.heavyImpact();
    setState(() {
      _wrongL = l;
      _wrongR = i;
      _left = null;
    });
    Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _wrongL = _wrongR = null);
    });
    if (_mistakes >= 2) {
      _finished = true;
      widget.onResult(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final reveal = widget.locked;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  for (final i in t.leftOrder)
                    _tile(context, t.pairs[i].$1, done: _done.contains(i) || reveal, selected: _left == i, wrong: _wrongL == i,
                        onTap: () => _tapLeft(i), tag: reveal ? i + 1 : null),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                children: [
                  for (final i in t.rightOrder)
                    _tile(context, t.pairs[i].$2, done: _done.contains(i) || reveal, selected: false, wrong: _wrongR == i,
                        onTap: () => _tapRight(i), tag: reveal ? i + 1 : null),
                ],
              ),
            ),
          ],
        ),
        if (!reveal)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _mistakes == 0 ? 'Tap one on the left, then its match on the right.' : '1 slip allowed. Careful now!',
              style: TextStyle(color: context.lf.muted, fontSize: 12.5),
            ),
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, String text,
      {required bool done, required bool selected, required bool wrong, required VoidCallback onTap, int? tag}) {
    final lf = context.lf;
    final bg = wrong
        ? lf.dangerSoft
        : done
            ? lf.successSoft
            : selected
                ? kYellow
                : lf.card;
    final border = wrong ? lf.danger : (done ? lf.success : (selected ? lf.ink : lf.border));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: selected ? 2 : 1.4),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Row(
              children: [
                if (tag != null) ...[
                  Text('$tag', style: TextStyle(color: lf.success, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: text.runes.length <= 2 ? 36 : null,
                      fontWeight: FontWeight.w600,
                      color: selected && !done ? kInk : lf.text,
                      decoration: done && !wrong ? null : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
