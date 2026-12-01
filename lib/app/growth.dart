import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:in_app_update/in_app_update.dart';

import '../app/theme.dart';
import '../data/store.dart';
import '../ui/settings_screen.dart' show kAppVersion;

/// Plain-language release notes shown once after an update. Keep each version short; add a
/// new entry for every release (a version without one shows nothing).
const kWhatsNew = <String, List<String>>{
  // 2.0.1 and 2.0.2 were never released: everything since 2.0.0 is in one note.
  '2.0.3': [
    'Google Pay works: LockFeed no longer uses Accessibility. Restart your phone once after this update.',
    'Buddy shows your real scroll minutes in Instagram and YouTube. Pick his voice in Settings.',
    'Pro: daily time limits per app, Ultra lock and Bedtime strict.',
    'Faster setup: the lock is on in about two minutes.',
    'Fewer repeated questions, 70 new world general-knowledge questions, and Learn English now uses everyday adult words.',
    'Many bug fixes.',
  ],
  '1.9.1': [
    'Try Pro free for a month through Google Play. The free plan locks 3 apps and keeps one exam topic of your choice.',
    'Over 1,500 new questions with explanations: 50 for each of 20 State PSCs, plus more NEET, JEE, UPSC and SSC/bank.',
    'New parent PIN: Settings, locked apps, Android Settings and uninstalling all need it.',
    'Fixed: on some phones the quiz did not open from the lock screen. It now always opens.',
    'The Reels bubble is darker and easier to see. Drag it anywhere. Buddy reacts to heavy scrolling and nudges you at milestones.',
    'Simpler setup that asks before choosing anything, and Focus Detox and your topics are back on Home.',
  ],
  '1.9.0': [
    'A redrawn Buddy, in the same style as the app icon.',
    'The Reels counter is now a small see-through bubble. Drag it anywhere, tap to hide it, and it fades by itself.',
    'Home is calm again: your count and your locked apps. Insights live in Stats.',
    'The friendly setup (with a sample quiz) is back.',
  ],
  '1.8.6': [
    'Simpler Home: your count, one helpful card, and your locked apps.',
    'A shorter Settings list. Less-used options are under “More settings”.',
    'Fixed the Reels counter stopping after the first reel.',
  ],
  '1.8.5': [
    'Fixed the Reels counter stopping after the first reel. It now counts each reel you actually watch.',
    'A steadier, clearer counter pill (no more flickering).',
    'The first question when you open a locked app is now quick, not a long chess puzzle.',
  ],
  '1.8.4': [
    'A steadier, clearer Reels counter pill (no more flickering).',
    'The first question when you open a locked app is now quick, not a long chess puzzle.',
    'Fixed a “locked” box that could get stuck on screen after minimising a locked app.',
  ],
  '1.8.3': [
    'A steadier Reels counter pill: no more flickering.',
    'Fixed a “locked” box that could get stuck on screen after minimising a locked app.',
    'A clearer permission screen: you tap “Agree and turn on” before the Accessibility step.',
  ],
  '1.8.2': [
    'Fixed a “locked” box that could get stuck on screen after minimising a locked app.',
    'Fixed the Reels counter pill flickering and not counting on some phones.',
    'A clearer permission screen: you tap “Agree and turn on” before the Accessibility step.',
  ],
  '1.8.1': [
    'Fixed the Reels counter pill flickering and not counting on some phones.',
    'A clearer permission screen: you tap “Agree and turn on” before the Accessibility step.',
    'New insights, daily puzzle, exam countdown and a weekly card to share.',
  ],
  '1.8.0': [
    'A smarter Reels and Shorts counter that works on more phones.',
    'New insights: your danger hours, what learning does to your scrolling, and where your year is going.',
    'Skipping through questions is harder: read the answer after a miss.',
    'Your free month is now visible, and if Pro ends your extra apps are paused, not lost.',
    'A simpler Home and a 3-step setup.',
    'Daily puzzle, exam countdown and a weekly card to share.',
    'Brain Score is now Scroll IQ.',
  ],
};

/// Things that keep the app fresh and growing: "what's new" after an update, an "update
/// available" prompt (Google Play in-app updates), and a well-timed review request.
/// At most one of them shows per launch, so the app never nags.
class Growth {
  static bool _ranThisLaunch = false;

  static Future<void> afterHomeOpens(BuildContext context, Store store) async {
    if (_ranThisLaunch) return;
    _ranThisLaunch = true;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!context.mounted) return;
    if (await _whatsNew(context, store)) return;
    if (!context.mounted) return;
    if (await checkUpdate(context, store)) return;
    if (!context.mounted) return;
    await _maybeAskReview(store);
  }

  // ── What's new ──

  static Future<bool> _whatsNew(BuildContext context, Store store) async {
    final seen = store.lastSeenVersion;
    if (seen == kAppVersion) return false;
    await store.setLastSeenVersion(kAppVersion);
    final notes = kWhatsNew[kAppVersion];
    // A brand-new install has nothing to compare with.
    if (seen.isEmpty || notes == null || !context.mounted) return false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('What’s new in $kAppVersion', style: sheet.tt.headlineSmall),
              const SizedBox(height: 12),
              for (final n in notes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 18, color: sheet.lf.success),
                      const SizedBox(width: 10),
                      Expanded(child: Text(n, style: const TextStyle(height: 1.35))),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              FilledButton(onPressed: () => Navigator.pop(sheet), child: const Text('Got it')),
            ],
          ),
        ),
      ),
    );
    return true;
  }

  // ── Update available (Google Play in-app updates) ──

  /// Shows an update prompt if Google Play has a newer version. [force] (from Settings) ignores
  /// the "not more than every 2 days" limit and says so when you're up to date. Returns true if
  /// a prompt was shown.
  static Future<bool> checkUpdate(BuildContext context, Store store, {bool force = false}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - store.lastUpdatePromptAt < const Duration(days: 2).inMilliseconds) return false;
    AppUpdateInfo info;
    try {
      info = await InAppUpdate.checkForUpdate();
    } catch (_) {
      // Not installed from Google Play (or Play unavailable): nothing to offer.
      if (force && context.mounted) _snack(context, 'Updates come through Google Play.');
      return false;
    }
    if (!context.mounted) return false;
    if (info.updateAvailability != UpdateAvailability.updateAvailable) {
      if (force) _snack(context, 'You have the latest version.');
      return false;
    }
    await store.setLastUpdatePromptAt(now);
    // Priority 4-5 (set in the Play Console release) means a critical fix: update right away.
    if (info.updatePriority >= 4 && info.immediateUpdateAllowed) {
      try {
        await InAppUpdate.performImmediateUpdate();
      } catch (e) {
        // Best effort: the app works without it.
        debugPrint('LockFeed: in-app update failed: $e');
      }
      return true;
    }
    if (!info.flexibleUpdateAllowed || !context.mounted) return false;
    final go = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('A new version is ready', style: sheet.tt.headlineSmall),
              const SizedBox(height: 8),
              Text('Update LockFeed for the latest fixes and features. It downloads in the background, so you can keep using the app.',
                  style: TextStyle(color: sheet.lf.muted, height: 1.4)),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => Navigator.pop(sheet, true), child: const Text('Update now')),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(sheet, false),
                  child: Text('Later', style: TextStyle(color: sheet.lf.muted)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (go != true) return true;
    try {
      final r = await InAppUpdate.startFlexibleUpdate();
      if (r == AppUpdateResult.success) {
        await InAppUpdate.completeFlexibleUpdate();
      }
    } catch (_) {
      if (context.mounted) _snack(context, 'Couldn’t update right now. Try again from Google Play.');
    }
    return true;
  }

  // ── Review request ──

  /// Asks for a Play Store rating only after real value: answers given, a few days in, a streak,
  /// and never more than twice, 60 days apart. Google decides whether the dialog actually shows.
  static Future<void> _maybeAskReview(Store store) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final days = (now - store.installAt) / Duration.millisecondsPerDay;
    if (store.reviewPrompts >= 2 ||
        now - store.lastReviewPromptAt < const Duration(days: 60).inMilliseconds ||
        store.correct < 25 ||
        days < 3 ||
        (store.liveStreak < 2 && store.dailyStreak < 2)) {
      return;
    }
    try {
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return;
      await store.markReviewPrompted();
      await review.requestReview();
    } catch (e) {
      // Best effort: the app works without it.
      debugPrint('LockFeed: review prompt failed: $e');
    }
  }

  static void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
