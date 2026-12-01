import 'dart:async';

import 'package:flutter/services.dart';

class AppInfo {
  const AppInfo(this.package, this.label);
  final String package;
  final String label;
}

class LockConfig {
  const LockConfig({
    this.enabled = true,
    this.unlockMinutes = 0,
    this.scheduleEnabled = false,
    this.scheduleStart = 9 * 60,
    this.scheduleEnd = 22 * 60,
    this.dailySummary = true,
    this.nudges = 1,
    this.strict = false,
    this.detoxUntil = 0,
    this.relockOnLeave = false,
    this.detoxAll = false,
    this.reelsOn = true,
    this.islandOn = true,
    this.limits = const {},
    this.buddyTone = 0,
    this.detoxHard = false,
  });

  final bool enabled;
  /// 0 means "until you leave the app".
  final int unlockMinutes;
  final bool scheduleEnabled;
  final int scheduleStart;
  final int scheduleEnd;
  final bool dailySummary;

  /// 0 off, 1 evening only, 4 = four a day.
  final int nudges;
  final bool strict;

  /// Epoch ms; detox is active while now < detoxUntil.
  final int detoxUntil;

  /// Leaving an unlocked app ends its unlock, so the next open asks again.
  final bool relockOnLeave;

  /// Detox blocks the whole phone except essentials.
  final bool detoxAll;
  final bool reelsOn;
  final bool islandOn;

  /// Pro daily limits: package -> minutes per day.
  final Map<String, int> limits;

  /// What Buddy says while you scroll: 0 kind, 1 roast, 2 off.
  final int buddyTone;

  /// Ultra lock: the detox can't be ended or skipped (no emergency unlock, Settings blocked).
  final bool detoxHard;
  bool get inUltraLock => inDetox && detoxHard;

  bool get inDetox => DateTime.now().millisecondsSinceEpoch < detoxUntil;
  Duration get detoxLeft {
    final ms = detoxUntil - DateTime.now().millisecondsSinceEpoch;
    return Duration(milliseconds: ms > 0 ? ms : 0);
  }

  factory LockConfig.fromMap(Map m) => LockConfig(
        enabled: m['enabled'] as bool? ?? true,
        unlockMinutes: m['unlockMinutes'] as int? ?? 0,
        scheduleEnabled: m['scheduleEnabled'] as bool? ?? false,
        scheduleStart: m['scheduleStart'] as int? ?? 540,
        scheduleEnd: m['scheduleEnd'] as int? ?? 1320,
        dailySummary: m['dailySummary'] as bool? ?? true,
        nudges: m['nudges'] as int? ?? 1,
        strict: m['strict'] as bool? ?? false,
        detoxUntil: (m['detoxUntil'] as num?)?.toInt() ?? 0,
        relockOnLeave: m['relockOnLeave'] as bool? ?? false,
        detoxAll: m['detoxAll'] as bool? ?? false,
        reelsOn: m['reelsOn'] as bool? ?? true,
        islandOn: m['islandOn'] as bool? ?? true,
        limits: ((m['limits'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as num).toInt())),
        buddyTone: m['buddyTone'] as int? ?? 0,
        detoxHard: m['detoxHard'] as bool? ?? false,
      );
}

/// Thin wrapper over the `lockfeed/native` method channel.
class Native {
  Native._();

  static const _ch = MethodChannel('lockfeed/native');
  static final Map<String, Uint8List?> _icons = {};
  static final Map<String, Future<Uint8List?>> _pending = {};
  static List<AppInfo>? _apps;

  /// Fake device state for rendering store screenshots (see lib/screenshot_main.dart).
  static List<AppInfo>? demoApps;
  static Set<String>? demoLocked;

  static Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static void setHandler(Future<dynamic> Function(MethodCall call) handler) => _ch.setMethodCallHandler(handler);

  static Future<List<AppInfo>> installedApps({bool refresh = false}) async {
    if (demoApps != null) return demoApps!;
    if (_apps != null && !refresh) return _apps!;
    final raw = await _call<List>('getInstalledApps') ?? const [];
    _apps = raw
        .cast<Map>()
        .map((m) => AppInfo(m['package'] as String, m['label'] as String))
        .toList(growable: false);
    return _apps!;
  }

  static Uint8List? cachedIcon(String pkg) => _icons[pkg];

  static Future<Uint8List?> icon(String pkg) {
    if (_icons.containsKey(pkg)) return Future.value(_icons[pkg]);
    return _pending[pkg] ??= _call<Uint8List>('getAppIcon', {'package': pkg, 'size': 112}).then((v) {
      _icons[pkg] = v;
      _pending.remove(pkg);
      return v;
    });
  }

  static Future<String> appLabel(String pkg) async => await _call<String>('getAppLabel', {'package': pkg}) ?? pkg;

  static Future<Set<String>> lockedApps() async =>
      demoLocked ?? (await _call<List>('getLockedApps') ?? const []).cast<String>().toSet();

  static Future<void> setLockedApps(Set<String> apps) => _call('setLockedApps', {'apps': apps.toList()});

  /// A plain notification about the user's plan (for example, Pro has ended).
  static Future<void> notify(String title, String body) => _call('notify', {'title': title, 'body': body});

  /// Parent PIN on: Android Settings and uninstall screens show the PIN pad first.
  static Future<void> setPinGuard(bool on) => _call('setPinGuard', {'on': on});

  /// A pending "lost PIN and code" reset takes effect at [at] (epoch ms); 0 cancels it.
  static Future<void> setPinResetAt(int at) => _call('setPinResetAt', {'at': at});

  /// Packages the gate guards with the parent PIN instead of a quiz (same list as LockStore).
  static const pinGuarded = {
    'com.android.settings',
    'com.google.android.packageinstaller',
    'com.android.packageinstaller',
    'com.miui.packageinstaller',
    'com.android.vending',
  };

  /// Fake config for store screenshots.
  static LockConfig? demoConfig;

  static Future<LockConfig> config() async {
    if (demoConfig != null) return demoConfig!;
    final m = await _call<Map>('getConfig');
    return m == null ? const LockConfig() : LockConfig.fromMap(m);
  }

  static Future<void> setConfig({
    bool? enabled,
    int? unlockMinutes,
    bool? scheduleEnabled,
    int? scheduleStart,
    int? scheduleEnd,
    bool? dailySummary,
    int? nudges,
    bool? strict,
    int? detoxUntil,
    bool? relockOnLeave,
    bool? detoxAll,
    bool? reelsOn,
    bool? islandOn,
    Map<String, int>? limits,
    int? buddyTone,
    bool? detoxHard,
  }) =>
      _call('setConfig', {
        'enabled': enabled,
        'unlockMinutes': unlockMinutes,
        'scheduleEnabled': scheduleEnabled,
        'scheduleStart': scheduleStart,
        'scheduleEnd': scheduleEnd,
        'dailySummary': dailySummary,
        'nudges': nudges,
        'strict': strict,
        'detoxUntil': detoxUntil,
        'relockOnLeave': relockOnLeave,
        'detoxAll': detoxAll,
        'reelsOn': reelsOn,
        'islandOn': islandOn,
        'limits': limits,
        'buddyTone': buddyTone,
        'detoxHard': detoxHard,
      });

  /// Daily limit state for [pkg]: {limit, extra, usedMin, reached}.
  static Future<Map> limitInfo(String pkg) async => await _call<Map>('limitInfo', {'package': pkg}) ?? const {};

  /// Extra minutes for today on top of [pkg]'s limit (parent PIN or the hard challenge).
  static Future<void> addLimitExtra(String pkg, int minutes) =>
      _call('addLimitExtra', {'package': pkg, 'minutes': minutes});

  /// Minutes spent in Instagram/YouTube (scroll apps) today.
  static Future<int> scrollMinutesToday() async => await _call<int>('scrollMinutesToday') ?? 0;

  /// The lock service is actually connected (not just switched on in Settings).
  static Future<bool> serviceAlive() async => demoApps != null || (await _call<bool>('serviceAlive') ?? false);

  static Future<bool> isAccessibilityEnabled() async =>
      demoApps != null || (await _call<bool>('isAccessibilityEnabled') ?? false);
  static Future<void> openAccessibilitySettings() => _call('openAccessibilitySettings');

  /// The two permissions the lock needs: {usage, overlay}.
  static Future<Map<String, bool>> lockPermissions() async {
    if (demoApps != null) return {'usage': true, 'overlay': true};
    final m = await _call<Map>('lockPermissions');
    return {'usage': m?['usage'] == true, 'overlay': m?['overlay'] == true};
  }

  static Future<void> openUsageAccess() => _call('openUsageAccess');
  static Future<void> openOverlaySettings() => _call('openOverlaySettings');

  /// The optional exact Reels counter (an Accessibility service; Google Pay may block payments while it's on).
  static Future<bool> exactCounterEnabled() async => await _call<bool>('exactCounterEnabled') ?? false;
  static Future<void> openExactCounter() => _call('openExactCounter');
  static Future<void> openBatterySettings() => _call('openBatterySettings');
  static Future<void> openAppSettings() => _call('openAppSettings');

  static Future<bool> notificationsAllowed() async => await _call<bool>('notificationsAllowed') ?? false;
  static Future<void> openNotificationSettings() => _call('openNotificationSettings');
  static Future<void> requestNotificationPermission() => _call('requestNotificationPermission');
  static Future<void> previewDailySummary([int slot = 3]) => _call('previewDailySummary', {'slot': slot});
  static Future<void> updateWidget() => _call('updateWidget');

  /// Fake reels counts for store screenshots.
  static Map<String, Map<String, int>>? demoReels;

  /// Fake hour-by-hour data for screenshots: kind ('reels' | 'usage') -> day -> 24 values.
  static Map<String, Map<String, List<int>>>? demoHours;

  /// day → package → estimated Reels/Shorts watched, oldest first.
  static Future<Map<String, Map<String, int>>> reels(int days) async {
    if (demoReels != null) return demoReels!;
    final raw = await _call<Map>('getReels', {'days': days}) ?? const {};
    return raw.map((d, apps) => MapEntry(
          d as String,
          (apps as Map).map((p, v) => MapEntry(p as String, (v as num).toInt())),
        ));
  }

  /// Phone maker info: {brand, xiaomi, needsGuide, popupAllowed}.
  static Future<Map<String, dynamic>> oemInfo() async =>
      (await _call<Map>('oemInfo'))?.cast<String, dynamic>() ?? const {};

  /// Hour-by-hour history, oldest day first. [kind]: 'reels' (count) or 'usage' (minutes).
  static Future<Map<String, List<int>>> hours(String kind, int days) async {
    if (demoHours != null) return demoHours![kind] ?? const {};
    final raw = await _call<Map>('getHours', {'kind': kind, 'days': days}) ?? const {};
    return raw.map((d, v) => MapEntry(d as String, (v as List).map((e) => (e as num).toInt()).toList()));
  }

  /// When a reels-style screen was last seen / a reel last counted (ms since epoch, 0 = never).
  /// Start recording what the Reels counter sees (structure only) for [seconds].
  static Future<void> diagStart(int seconds) => _call('diagStart', {'seconds': seconds});

  /// The recording as shareable text.
  static Future<String> diagReport() async => await _call<String>('diagReport') ?? '';

  static Future<Map<String, dynamic>> reelStatus() async =>
      (await _call<Map>('reelStatus'))?.cast<String, dynamic>() ?? const {};

  /// Forget that the lock was found off (the user has seen the warning).
  static Future<void> clearLockWasOff() => _call('clearLockWasOff');

  /// page: 'popup', 'autostart' or 'battery'.
  static Future<void> openOem(String page) => _call('openOem', {'page': page});

  /// Fake usage for store screenshots.
  static Map<String, Map<String, List<int>>>? demoUsage;

  /// day (yyyy-mm-dd) → package → [milliseconds in app, opens], oldest first.
  static Future<Map<String, Map<String, List<int>>>> usage(int days) async {
    if (demoUsage != null) return demoUsage!;
    final raw = await _call<Map>('getUsage', {'days': days}) ?? const {};
    return raw.map((d, apps) => MapEntry(
          d as String,
          (apps as Map).map((p, v) => MapEntry(p as String, (v as List).map((e) => (e as num).toInt()).toList())),
        ));
  }

  static Future<void> grantUnlock(String pkg, int minutes) =>
      _call('grantUnlock', {'package': pkg, 'minutes': minutes});
  static Future<void> revokeUnlocks() => _call('revokeUnlocks');

  static Future<AppInfo?> lockTarget() async {
    final m = await _call<Map>('getLockTarget');
    if (m == null) return null;
    return AppInfo(m['package'] as String, m['label'] as String);
  }

  static Future<void> closeGate({required bool openApp}) => _call('closeGate', {'openApp': openApp});
  static Future<bool> launchApp(String pkg) async => await _call<bool>('launchApp', {'package': pkg}) ?? false;
}
