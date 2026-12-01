import 'package:flutter/foundation.dart';

import '../app/native.dart';
import '../data/store.dart';
import 'pro.dart';

/// What happens to the user's setup when Pro starts or ends. The principle: nothing the user
/// built is thrown away, and nothing changes without warning. When Pro ends, every lock keeps
/// working for [kGraceDays] days while the user picks which [kFreeAppLimit] apps to keep; only
/// then are the extra apps paused (they come back with Pro). Pro-only modes switch off.
class ProLifecycle {
  /// Set to the number of apps switched back on, so Home can say so once.
  static final restored = ValueNotifier<int>(0);

  /// Pro (or the free month) ended: start the grace period and tell the user.
  static Future<void> ended(Store store, {bool trial = false}) async {
    final locked = await Native.lockedApps();
    final over = locked.length > kFreeAppLimit;
    if (over && store.graceUntil == 0) {
      await store.setGraceUntil(DateTime.now().add(const Duration(days: kGraceDays)).millisecondsSinceEpoch);
    }
    await Native.setConfig(strict: false, detoxAll: false, limits: const {});
    // A Focus Detox is a Pro mode: end it, or the user is stuck behind a paywall they can't get past.
    // (An Ultra lock the user chose stays until its time is up, as promised.)
    final cfg = await Native.config();
    if (cfg.inDetox && !cfg.detoxHard) {
      await Native.setConfig(detoxUntil: 0);
      await store.markDetox(0, 0);
    }
    await store.ensureFreeTopic();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - store.planNoticeAt < const Duration(days: 7).inMilliseconds) return;
    await store.setPlanNoticeAt(now);
    await Native.notify(
      trial ? 'Your free month of Pro has ended' : 'Your Pro has ended',
      over
          ? 'LockFeed keeps working. The free plan locks $kFreeAppLimit apps: open LockFeed within $kGraceDays days to '
              'choose which to keep, or we keep your $kFreeAppLimit most-used.'
          : 'LockFeed keeps working free with $kFreeAppLimit locked apps and one exam topic of your choice.',
    );
  }

  /// The grace period is over and more than [kFreeAppLimit] apps are still locked: keep the most-used,
  /// pause the rest. Safe to call any time (does nothing otherwise).
  static Future<void> applyGraceIfDue(Store store) async {
    if (store.hasPro || store.graceUntil == 0) return;
    if (DateTime.now().millisecondsSinceEpoch < store.graceUntil) return;
    await store.setGraceUntil(0);
    final locked = await Native.lockedApps();
    if (locked.length <= kFreeAppLimit) return;
    final usage = await Native.usage(30);
    final ms = <String, int>{};
    for (final day in usage.values) {
      day.forEach((pkg, v) => ms[pkg] = (ms[pkg] ?? 0) + v[0]);
    }
    final ranked = locked.toList()..sort((a, b) => (ms[b] ?? 0).compareTo(ms[a] ?? 0));
    final keep = ranked.take(kFreeAppLimit).toSet();
    await store.setPausedApps({...store.pausedApps, ...ranked.skip(kFreeAppLimit)}.toList());
    await Native.setLockedApps(keep);
  }

  /// Free users with room under the limit (only if the limit is ever raised) get their most-used paused apps back.
  static Future<void> fillFreeSlots(Store store) async {
    if (store.hasPro || store.inGrace || store.pausedApps.isEmpty) return;
    final locked = await Native.lockedApps();
    final room = kFreeAppLimit - locked.length;
    if (room <= 0) return;
    final back = store.pausedApps.take(room).toList();
    await Native.setLockedApps({...locked, ...back});
    await store.setPausedApps(store.pausedApps.skip(room).toList());
  }

  /// Pro (re)started: switch paused apps back on. Returns how many came back.
  static Future<int> started(Store store) async {
    if (store.graceUntil != 0) await store.setGraceUntil(0);
    final paused = store.pausedApps;
    if (paused.isEmpty) return 0;
    final locked = await Native.lockedApps();
    await Native.setLockedApps({...locked, ...paused});
    final n = paused.length;
    await store.setPausedApps(const []);
    restored.value = n;
    return n;
  }
}
