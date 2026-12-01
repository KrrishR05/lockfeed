import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';
import '../data/categories.dart';
import '../data/store.dart';
import '../ui/widgets.dart';
import 'billing.dart';
import 'paywall.dart';
import 'pro.dart';

/// Where users manage, resume or cancel the subscription.
final kManageSubscriptionUrl = Uri.parse(
  'https://play.google.com/store/account/subscriptions?sku=$kProProductId&package=com.lockfeed.myapp',
);

Future<void> openManageSubscription() => launchUrl(kManageSubscriptionUrl, mode: LaunchMode.externalApplication);

/// What Pro did for this user so far, in plain words. Empty when there's nothing to say.
List<String> proRecap(Store s) => [
      if (s.proQuestions > 0) '${s.proQuestions} Pro question${s.proQuestions == 1 ? '' : 's'} answered',
      if (s.proDetoxMin >= 30) '${(s.proDetoxMin / 60).toStringAsFixed(s.proDetoxMin >= 600 ? 0 : 1)} hours of detox',
      if (s.pausedApps.isNotEmpty) '${s.pausedApps.length} more app${s.pausedApps.length == 1 ? '' : 's'} protected',
    ];

/// Is there anything to say about Pro right now? (Home shows one card at a time.)
bool proStatusVisible(Store s) => s.pro ? (s.trialDay != null || !s.proRenews) : s.proEver;

/// Home card that shows where the user stands with Pro, and what they'd lose: the free-month
/// counter, the "ends soon" warning, and the win-back card after Pro ends.
class ProStatusCard extends StatelessWidget {
  const ProStatusCard({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final regular = Billing.instance.regularPrice;
    if (store.pro) {
      final day = store.trialDay;
      final cancelled = !store.proRenews;
      if (day == null && !cancelled) return const SizedBox.shrink(); // a paying user needs no banner
      final left = day == null ? null : kTrialDays - day;
      final soon = cancelled || (left != null && left <= 6);
      final recap = proRecap(store);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Panel(
          color: soon ? lf.accentSoft : null,
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const ProBadge(small: true),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cancelled
                          ? 'Pro is set to end'
                          : soon
                              ? 'Your free month ends in ${left == 0 ? 'less than a day' : '$left day${left == 1 ? '' : 's'}'}'
                              : 'Free month · day $day of $kTrialDays',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                cancelled
                    ? 'When it ends, extra locked apps pause and Pro topics, Detox and Ultra-strict switch off.'
                    : soon
                        ? 'Then $regular/month, renewing until you cancel.'
                        : 'Everything in LockFeed is unlocked. Make the most of it.',
                style: TextStyle(color: lf.muted, fontSize: 13, height: 1.35),
              ),
              if (soon && recap.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('So far: ${recap.join(' · ')}.', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ],
              if (soon)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: openManageSubscription,
                    child: Text(cancelled ? 'Keep Pro' : 'Manage in Google Play'),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    if (!store.proEver) return const SizedBox.shrink();
    final recap = proRecap(store);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        onTap: () => openPro(context, reason: 'Get your Pro features back'),
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            const ProBadge(small: true),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pro has ended', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    store.pausedApps.isNotEmpty
                        ? '${store.pausedApps.length} of your apps are paused. Pro switches them back on.'
                        : recap.isNotEmpty
                            ? 'You had ${recap.first}. Pick up where you left off.'
                            : 'Get Detox, every topic and unlimited apps back.',
                    style: TextStyle(color: lf.muted, fontSize: 13, height: 1.35),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: lf.muted),
          ],
        ),
      ),
    );
  }
}

/// Shown once after Pro ends: what changed, what they had, and one clear way back.
Future<void> showProEnded(BuildContext context, Store store) async {
  await store.ackProEnded();
  if (!context.mounted || store.pro) return;
  final recap = proRecap(store);
  final paused = store.pausedApps.length;
  final trialOnly = store.onFreeTrial;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(trialOnly ? 'Your free month has ended' : 'Your Pro has ended', style: sheet.tt.headlineSmall),
            const SizedBox(height: 6),
            Text('LockFeed still works. Here’s what changed:', style: TextStyle(color: sheet.lf.muted, height: 1.4)),
            const SizedBox(height: 14),
            _Line(
              Icons.apps_rounded,
              paused > 0
                  ? '$paused app${paused == 1 ? '' : 's'} paused. Your top $kFreeAppLimit stay locked.'
                  : store.inGrace
                      ? 'The free plan locks $kFreeAppLimit apps. All your locks keep working for ${store.graceDaysLeft} more day${store.graceDaysLeft == 1 ? '' : 's'}: choose which to keep in Locked apps. After that we keep your $kFreeAppLimit most-used.'
                      : 'You can lock up to $kFreeAppLimit apps.',
            ),
            _Line(
              Icons.school_rounded,
              store.freeTopic == null
                  ? 'JEE, NEET, UPSC, Coding, Piano and Focus are Pro.'
                  : 'Your free exam topic stays: ${categoryById(store.freeTopic!).name}. The other Pro topics, Piano and Focus are Pro.',
            ),
            const _Line(Icons.spa_rounded, 'Detox and Ultra-strict are switched off.'),
            if (recap.isNotEmpty) ...[
              const SizedBox(height: 10),
              Panel(
                flat: true,
                color: sheet.lf.accentSoft,
                borderColor: Colors.transparent,
                child: Text('With Pro you had: ${recap.join(' · ')}.', style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4)),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () {
                Navigator.pop(sheet);
                openPro(context, reason: 'Get your Pro features back');
              },
              child: const Text('Get Pro back'),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(sheet),
                child: Text('Continue free', style: TextStyle(color: sheet.lf.muted)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: context.lf.text),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(height: 1.35))),
          ],
        ),
      );
}
