import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../data/store.dart';
import '../ui/buddy.dart';
import '../ui/onboarding.dart';
import '../ui/widgets.dart';
import 'billing.dart';
import 'pro.dart';
import 'pro_status.dart';

Future<void> openPro(BuildContext context, {String? reason}) =>
    Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => ProScreen(reason: reason)));

/// Returns true if the user has Pro; otherwise opens the paywall and returns false.
bool requirePro(BuildContext context, String reason) {
  if (context.store.hasPro) return true;
  openPro(context, reason: reason);
  return false;
}

class ProBadge extends StatelessWidget {
  const ProBadge({super.key, this.small = false});
  final bool small;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: small ? 5 : 8, vertical: small ? 1 : 3),
        decoration: BoxDecoration(
          color: kYellow,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: kInk, width: 1.2),
        ),
        child: Text(
          'PRO',
          style: TextStyle(fontSize: small ? 9 : 11, fontWeight: FontWeight.w800, color: kInk, letterSpacing: 0.6),
        ),
      );
}

class ProScreen extends StatelessWidget {
  const ProScreen({super.key, this.reason, this.onboarding = false, this.onDone});

  /// Why the paywall opened ("Lock more than 3 apps"), shown as a small line.
  final String? reason;

  /// In onboarding the secondary action reads "Continue free" and calls [onDone].
  final bool onboarding;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final billing = Billing.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([store, billing]),
      builder: (context, _) {
        final lf = context.lf;
        if (store.pro && !onboarding) return _ProActive(store: store, onClose: () => Navigator.pop(context));
        // A prize only counts if Google Play will really give it to this account. An old result
        // whose offer is gone (the retired ₹49) counts as unscratched, so they get a fresh card.
        final stored = giftByKey(store.giftOffer);
        final gift = stored != null && billing.offerAvailable(stored) ? stored : null;
        final missed = store.giftOffer == kNoPrizeKey;
        final hasCards = billing.ready && kGiftOffers.any(billing.offerAvailable);
        final canScratch = hasCards && gift == null && !missed;
        final showCard = hasCards && (gift != null || missed || canScratch);
        final trial = billing.ready && billing.offerAvailable(kFreeMonthOffer);
        final action = _action(billing, gift: gift, canScratch: canScratch, trial: trial);
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                if (!onboarding)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const LogoMark(size: 46),
                          const SizedBox(width: 10),
                          Text('LockFeed', style: context.tt.headlineMedium),
                          const SizedBox(width: 8),
                          const ProBadge(),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        onboarding ? 'Want the full experience?' : 'Make every unlock count.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: lf.muted, fontSize: 15),
                      ),
                      if (reason != null) ...[
                        const SizedBox(height: 10),
                        Center(child: Pill(reason!, icon: Icons.lock_outline_rounded, color: lf.text)),
                      ],
                      const SizedBox(height: 18),
                      if (showCard) ...[
                        ScratchCard(store: store, gift: gift, missed: missed),
                        const SizedBox(height: 20),
                      ] else if (billing.ready) ...[
                        _PriceHero(trial: trial, regular: billing.regularPrice),
                        const SizedBox(height: 20),
                      ],
                      const _PlanTable(),
                      const SizedBox(height: 16),
                      Text(
                        _terms(billing, gift: action.offer == gift ? gift : null, trialFirst: action.offer == kFreeMonthOffer),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: lf.muted, fontSize: 11.5, height: 1.4),
                      ),
                      if (kDebugMode) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => store.setPro(!store.pro),
                          child: Text('Debug only: toggle Pro (now ${store.pro ? 'on' : 'off'})'),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 10),
                  child: Column(
                    children: [
                      if (billing.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(billing.error!, style: TextStyle(color: lf.danger, fontSize: 13)),
                        ),
                      FilledButton(
                        // The label, the price in the terms and the checkout sheet always describe the
                        // same offer: all three come from `action`.
                        onPressed: !action.enabled || billing.busy ? null : () => billing.buy(action.offer),
                        child: billing.busy
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: kInk))
                            : Text(action.label),
                      ),
                      if (!onboarding && billing.annualAvailable && billing.annualPrice != null)
                        TextButton(
                          onPressed: billing.busy ? null : billing.buyAnnual,
                          child: Text(
                            billing.annualSavePercent == null
                                ? 'Or ${billing.annualPrice}/year'
                                : 'Or ${billing.annualPrice}/year (save ${billing.annualSavePercent}%)',
                          ),
                        ),
                      if (gift != null && action.offer != gift)
                        TextButton(
                          onPressed: billing.busy ? null : () => billing.buy(gift),
                          child: Text('Or pay ${giftPrice(gift, billing.offerPrice(gift))} for the first month, no free trial'),
                        ),
                      if (!onboarding && trial && action.offer != kFreeMonthOffer)
                        TextButton(
                          onPressed: billing.busy ? null : () => billing.buy(kFreeMonthOffer),
                          child: const Text('Or try 1 month free first'),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: onboarding ? onDone : () => Navigator.pop(context),
                              child: Text(onboarding ? 'No thanks' : 'Not now', style: TextStyle(color: lf.muted)),
                            ),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: billing.available ? billing.restore : null,
                              child: Text('Restore purchase', style: TextStyle(color: lf.muted)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// What the main button does. Offers are only used when Play really has them for this account.
  ({String label, GiftOffer? offer, bool enabled}) _action(
    Billing billing, {
    required GiftOffer? gift,
    required bool canScratch,
    required bool trial,
  }) {
    if (billing.loading) return (label: 'Loading…', offer: null, enabled: false);
    if (!billing.ready) return (label: 'Can’t reach Google Play. Check your connection', offer: null, enabled: false);
    // The free month is the best deal, so it leads whenever this account can get it; a won card
    // price is offered right under it.
    if (trial) return (label: 'Start 1 month free', offer: kFreeMonthOffer, enabled: true);
    if (gift != null) {
      return (label: 'Get Pro · ${giftPrice(gift, billing.offerPrice(gift))} first month', offer: gift, enabled: true);
    }
    if (canScratch) return (label: 'Scratch your card first', offer: null, enabled: false);
    return (label: 'Get Pro · ${billing.regularPrice}/month', offer: null, enabled: true);
  }

  /// Every price here comes from Google Play, so the screen always matches the checkout sheet.
  /// The regular price is always stated next to any introductory price.
  String _terms(Billing billing, {required GiftOffer? gift, required bool trialFirst}) {
    final regular = billing.regularPrice;
    final price = gift == null ? null : giftPrice(gift, billing.offerPrice(gift));
    final intro = price != null
        ? '$price for the first month, then '
        : trialFirst
            ? 'Free until ${fmtDay(DateTime.now().add(const Duration(days: kTrialDays)))}, then '
            : '';
    final yearly = !onboarding && billing.annualPrice != null
        ? ' The yearly plan is ${billing.annualPrice}/year and renews every year.'
        : '';
    return '$intro$regular/month. Renews automatically until you cancel.$yearly '
        'Cancel anytime in Google Play → Payments & subscriptions, at least 24 hours before renewal.';
  }
}

class _PlanTable extends StatelessWidget {
  const _PlanTable();

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(flex: 5, child: SizedBox()),
              Expanded(flex: 3, child: Text('Free', textAlign: TextAlign.center, style: TextStyle(color: lf.muted, fontWeight: FontWeight.w700))),
              const Expanded(flex: 3, child: Center(child: ProBadge())),
            ],
          ),
          const SizedBox(height: 6),
          for (final row in kPlanRows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.$1, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        Text(row.$3, style: TextStyle(color: lf.muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Center(
                      child: row.$2 == null
                          ? Icon(Icons.remove_rounded, color: lf.muted, size: 18)
                          : Text(
                              row.$2!.length > 12 ? 'Basic' : row.$2!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: lf.muted, fontSize: 12),
                            ),
                    ),
                  ),
                  Expanded(flex: 3, child: Center(child: Icon(Icons.check_circle_rounded, color: lf.success, size: 20))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Shown instead of the offer when there's no scratch card to show: one clear price.
class _PriceHero extends StatelessWidget {
  const _PriceHero({required this.trial, required this.regular});
  final bool trial;
  final String regular;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return Panel(
      color: lf.accentSoft,
      child: Row(
        children: [
          const LockBuddy(mood: BuddyMood.proud, size: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(trial ? '1 month free' : '$regular/month',
                    style: TextStyle(fontFamily: kHand, fontSize: 34, height: 1.05, color: lf.text)),
                Text(trial ? 'then $regular/month. Cancel anytime.' : 'Cancel anytime in Google Play.',
                    style: TextStyle(color: lf.muted, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProActive extends StatelessWidget {
  const _ProActive({required this.store, required this.onClose});
  final Store store;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final day = store.trialDay;
    final status = !store.proRenews
        ? 'Renewal is off. Pro will end at the end of this period.'
        : day != null
            ? 'Free month: day $day of $kTrialDays. Then ${Billing.instance.regularPrice}/month until you cancel.'
            : 'Every topic, Kids mode, Detox, Ultra-strict, Piano and full stats are unlocked. Thank you for supporting LockFeed.';
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              const SuccessBurst(icon: Icons.workspace_premium_rounded, size: 100),
              Text('You’re Pro', style: context.tt.headlineLarge),
              const SizedBox(height: 8),
              Text(status, textAlign: TextAlign.center, style: TextStyle(color: context.lf.muted, height: 1.4)),
              const Spacer(),
              FilledButton(onPressed: onClose, child: const Text('Let’s go')),
              TextButton(
                onPressed: openManageSubscription,
                child: Text('Manage or cancel in Google Play', style: TextStyle(color: context.lf.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Scratch card ─────────────────────────

/// A scratch card (like the ones in payment apps): scratch the coating with a finger to reveal
/// a genuinely random first-month offer. The draw happens on the first scratch and is saved
/// once the card is revealed, so the rest of the screen can't give the result away early.
class ScratchCard extends StatefulWidget {
  const ScratchCard({super.key, required this.store, this.gift, this.missed = false});
  final Store store;

  /// The prize already drawn for this account (null until scratched, or when it had no prize).
  final GiftOffer? gift;

  /// Scratched, and the card said "Better luck next time".
  final bool missed;

  @override
  State<ScratchCard> createState() => _ScratchCardState();
}

class _ScratchCardState extends State<ScratchCard> with SingleTickerProviderStateMixin {
  final List<List<Offset>> _strokes = [];
  final Set<int> _cells = {};
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 380))
    ..addStatusListener((s) {
      if (s != AnimationStatus.completed) return;
      if (_drawn && !_saved) widget.store.setGiftOffer(_draw?.key ?? kNoPrizeKey);
      if (mounted) setState(() {});
    });
  static const _cols = 12, _rows = 7;

  /// This card's draw, kept here until the reveal finishes.
  bool _drawn = false;
  GiftOffer? _draw;

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  /// The result is saved in the store (an earlier visit, or this card after its reveal).
  bool get _saved => widget.gift != null || widget.missed;
  GiftOffer? get _prize => widget.gift ?? (_drawn ? _draw : null);
  bool get _noPrize => widget.missed || (_drawn && _draw == null);
  bool get _revealed => (_saved || _drawn) && (_fade.isCompleted || _strokes.isEmpty);

  void _start(Offset p) {
    if (!_saved && !_drawn) {
      // Draw only among prizes this Google account can actually get.
      _draw = drawGift(null, _available(Billing.instance));
      _drawn = true;
      HapticFeedback.mediumImpact();
    }
    setState(() => _strokes.add([p]));
  }

  void _move(Offset p, Size size) {
    if (_strokes.isEmpty || _fade.isAnimating || _fade.isCompleted) return;
    setState(() => _strokes.last.add(p));
    final cx = (p.dx / size.width * _cols).floor(), cy = (p.dy / size.height * _rows).floor();
    if (cx >= 0 && cy >= 0 && cx < _cols && cy < _rows) _cells.add(cy * _cols + cx);
    if (_cells.length > _cols * _rows * 0.45) {
      HapticFeedback.heavyImpact();
      _fade.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final billing = Billing.instance;
    final alreadyOpen = _saved && _strokes.isEmpty;
    return Column(
      children: [
        Text(
          alreadyOpen ? 'Your scratch card' : 'Scratch to reveal your offer',
          style: TextStyle(fontFamily: kHand, fontSize: 26, color: lf.text),
        ),
        if (!alreadyOpen)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('Win ${_prizes(billing)} for your first month. After that the regular price applies.',
                textAlign: TextAlign.center, style: TextStyle(color: lf.muted, fontSize: 12.5)),
          ),
        const SizedBox(height: 10),
        AspectRatio(
          aspectRatio: 1.75,
          child: LayoutBuilder(builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: lf.ink, width: 2.2),
                boxShadow: [BoxShadow(color: lf.ink, offset: const Offset(4, 4))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_prize != null)
                      _Prize(gift: _prize, billing: billing)
                    else if (_noPrize)
                      const _NoPrize()
                    else
                      const ColoredBox(color: Color(0xFFFFF7D6)),
                    if (!alreadyOpen)
                      AnimatedBuilder(
                        animation: _fade,
                        builder: (context, _) => IgnorePointer(
                          ignoring: _fade.isAnimating || _fade.isCompleted,
                          child: Opacity(
                            opacity: 1 - _fade.value,
                            child: GestureDetector(
                              onPanStart: (d) => _start(d.localPosition),
                              onPanUpdate: (d) => _move(d.localPosition, size),
                              child: CustomPaint(size: size, painter: _CoatingPainter(_strokes)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _noPrize && _revealed
                ? 'You get a new card with your next 30 right answers.'
                : 'Odds: ${giftOddsLine((g) => giftPrice(g, billing.offerPrice(g)), _available(billing))}',
            textAlign: TextAlign.center,
            style: TextStyle(color: lf.muted, fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

/// "₹30 or ₹40": the prizes at Play's real prices (India rounds ₹29 and ₹39 up).
String _prizes(Billing billing) => _available(billing).map((g) => giftPrice(g, billing.offerPrice(g))).join(' or ');

/// The prizes this account can really get: the draw, the odds and the text all use this list.
List<GiftOffer> _available(Billing billing) => kGiftOffers.where(billing.offerAvailable).toList();

/// Under the coating when the card had no prize.
class _NoPrize extends StatelessWidget {
  const _NoPrize();

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: dark ? const Color(0xFF2B2612) : const Color(0xFFFFF7D6),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          const LockBuddy(mood: BuddyMood.meh, size: 70),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Better luck\nnext time',
              style: TextStyle(fontFamily: kHand, fontSize: 34, height: 1.0, color: lf.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// What's under the coating, priced live from Google Play.
class _Prize extends StatelessWidget {
  const _Prize({required this.gift, required this.billing});
  final GiftOffer? gift;
  final Billing billing;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final g = gift;
    // Always Play's own price, never a hard-coded one.
    final label = g == null ? '' : (giftPrice(g, billing.offerPrice(g)));
    return Container(
      color: dark ? const Color(0xFF2B2612) : const Color(0xFFFFF7D6),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          const LockBuddy(mood: BuddyMood.proud, size: 70),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('You won', style: TextStyle(color: lf.muted, fontWeight: FontWeight.w700)),
                Text(
                  'First month\n$label',
                  style: TextStyle(fontFamily: kHand, fontSize: 34, height: 1.0, color: lf.text),
                ),
                const SizedBox(height: 4),
                Text('then ${billing.regularPrice}/month', style: TextStyle(color: lf.muted, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Yellow foil with ink hatching and the buddy; scratched strokes are cut out of it.
class _CoatingPainter extends CustomPainter {
  _CoatingPainter(this.strokes);
  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());
    canvas.drawRect(rect, Paint()..color = const Color(0xFFF6C834));
    final hatch = Paint()
      ..color = const Color(0x332A261F)
      ..strokeWidth = 2;
    for (var x = -size.height; x < size.width; x += 14) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), hatch);
    }
    final buddySize = size.height * 0.42;
    canvas.save();
    canvas.translate(size.width / 2 - buddySize / 2, size.height * 0.12);
    BuddyPainter(BuddyMood.happy).paint(canvas, Size(buddySize, buddySize));
    canvas.restore();
    final tp = TextPainter(
      text: const TextSpan(
        text: 'Scratch here',
        style: TextStyle(fontFamily: kHand, fontSize: 30, color: Color(0xFF1D1B17)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(size.width / 2 - tp.width / 2, size.height * 0.62));
    final clear = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = 38
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, 19, Paint()..blendMode = BlendMode.clear);
        continue;
      }
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final p in s.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, clear);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoatingPainter old) => true;
}

/// Every 30 right answers (main app only): a friendly nudge to open the Pro gift box.
Future<void> showProNudge(BuildContext context, Store store) async {
  final billing = Billing.instance;
  if (store.hasPro || !context.mounted || !billing.ready) return;
  // Counted only once it is really shown, so a "no prize" card isn't skipped for 30 answers.
  await store.coffeeShown();
  if (!context.mounted) return;
  final hasCard = kGiftOffers.any(billing.offerAvailable);
  // A card with no prize is replaced by a fresh one at each nudge; a won prize stays.
  if (hasCard && store.giftOffer == kNoPrizeKey) await store.setGiftOffer(null);
  if (!context.mounted) return;
  final prize = giftByKey(store.giftOffer);
  final waiting = prize != null && billing.offerAvailable(prize);
  await showModalBottomSheet<void>(
    context: context,
      isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.card_giftcard_rounded, size: 56, color: kYellow),
            const SizedBox(height: 8),
            Text('${store.correct} right answers!', textAlign: TextAlign.center, style: sheet.tt.headlineSmall),
            const SizedBox(height: 6),
            Text(
              waiting
                  ? 'Your ${giftPrice(prize, billing.offerPrice(prize))} first month is still waiting for you.'
                  : hasCard
                  ? 'You’ve earned a scratch card. Win ${_prizes(billing)} for your first month of Pro.'
                  : 'You’re on a roll. Pro adds every topic, Kids mode, Detox and unlimited locked apps.',
              textAlign: TextAlign.center,
              style: TextStyle(color: sheet.lf.muted, height: 1.4),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () {
                Navigator.pop(sheet);
                openPro(context);
              },
              child: Text(waiting ? 'Use my offer' : hasCard ? 'Scratch my card' : 'See Pro'),
            ),
            TextButton(onPressed: () => Navigator.pop(sheet), child: Text('Later', style: TextStyle(color: sheet.lf.muted))),
          ],
        ),
      ),
    ),
  );
}

/// Onboarding, after the gift box is skipped: a free month through Google Play.
/// Play enforces one trial per Google account, and shows its own price/renewal sheet.
class TrialWelcome extends StatelessWidget {
  const TrialWelcome({super.key, required this.onSkip});
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final billing = Billing.instance;
    return ListenableBuilder(
      listenable: billing,
      builder: (context, _) {
        final lf = context.lf;
        final canTrial = billing.ready && billing.offerAvailable(kFreeMonthOffer);
        const perks = [
          (Icons.hourglass_bottom_rounded, 'Daily time limits, Ultra lock and Bedtime strict'),
          (Icons.apps_rounded, 'Lock as many apps as you like'),
          (Icons.child_care_rounded, 'Kids mode: a question before your child’s games'),
          (Icons.spa_rounded, 'Focus Detox and Ultra-strict modes'),
          (Icons.school_rounded, 'JEE, NEET, Civil Services and Coding practice'),
          (Icons.piano_rounded, 'Piano, ear training and the Focus test'),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const Spacer(),
                const SuccessBurst(icon: Icons.card_giftcard_rounded, size: 90),
                Text('Not ready to pay?', textAlign: TextAlign.center, style: context.tt.headlineMedium),
                const SizedBox(height: 4),
                Text('Try every Pro feature free for 1 month.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: kHand, fontSize: 26, color: lf.text, height: 1.1)),
                const SizedBox(height: 18),
                Panel(
                  child: Column(
                    children: [
                      for (final p in perks)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(p.$1, size: 22, color: lf.text),
                              const SizedBox(width: 12),
                              Expanded(child: Text(p.$2, style: const TextStyle(fontWeight: FontWeight.w600))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const Spacer(),
                if (billing.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(billing.error!, style: TextStyle(color: lf.danger, fontSize: 13)),
                  ),
                FilledButton(
                  onPressed: canTrial && !billing.busy ? () => billing.buy(kFreeMonthOffer) : null,
                  child: billing.busy
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: kInk))
                      : Text(canTrial ? 'Start my free month' : (billing.loading ? 'Loading…' : 'Free month not available')),
                ),
                const SizedBox(height: 8),
                Text(
                  'Free for 1 month, then ${billing.regularPrice}/month through Google Play. Cancel anytime before the '
                  'trial ends and you won’t be charged. One free month per Google account.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: lf.muted, fontSize: 11.5, height: 1.35),
                ),
                TextButton(onPressed: onSkip, child: Text('Continue with the free plan', style: TextStyle(color: lf.muted))),
                const SizedBox(height: 4),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A Pro-only section for free users: blurred preview with a clean "unlock" label.
class ProLocked extends StatelessWidget {
  const ProLocked({super.key, required this.reason, required this.child, this.label = 'Tap to unlock'});
  final String reason;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return GestureDetector(
      onTap: () => openPro(context, reason: reason),
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Opacity(opacity: 0.6, child: child),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: lf.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: lf.ink, width: 1.6),
              boxShadow: [BoxShadow(color: lf.ink, offset: const Offset(2, 2))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ProBadge(small: true),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: lf.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
