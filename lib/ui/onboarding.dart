import 'package:flutter/material.dart';

import '../app/native.dart';
import '../app/scope.dart';
import '../app/theme.dart';
import '../data/categories.dart';
import '../data/store.dart';
import '../gate/gate_flow.dart';
import '../pro/billing.dart';
import '../pro/paywall.dart';
import '../pro/pro.dart';
import 'app_picker.dart';
import 'buddy.dart';
import 'kids_and_language.dart';
import 'phone_setup.dart';
import 'sources_screen.dart';
import 'widgets.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> with WidgetsBindingObserver {
  final _pages = PageController();
  final _name = TextEditingController();
  int _page = 0;
  late Set<String> _interests;
  Set<String> _locked = {};
  bool _a11y = false;
  bool _needsPhoneSetup = false;
  Map<String, dynamic> _oem = const {};

  // "Make it yours" choices (applied when leaving that page).
  final int _unlockMin = 10;
  final int _reels = 2; // 2 count + bubble, 1 count quietly, 0 off
  final int _nudges = 1;
  final int _strictness = 0; // 0 gentle (opens after 3 misses, Not now), 1 strict

  // Welcome, apps, permissions, topics, ready, Pro. The lock works after step 3 (council: first lock in ~2 min).
  static const _count = 6;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final store = context.store;
    _store = store;
    store.addListener(_onStore);
    _name.text = store.name;
    // Nothing is preselected for a new user: they choose what they love.
    _interests = store.onboarded ? store.interests.toSet() : <String>{};
    _prefillApps();
    store.markStep('opened');
    _checkA11y();
    _checkOem();
  }

  Future<void> _prefillApps() async {
    final store = context.store;
    final current = await Native.lockedApps();
    final apps = await Native.installedApps();
    if (!mounted) return;
    setState(() {
      _locked = current.isNotEmpty
          ? current
          : kSuggestedPackages
              .where(apps.map((a) => a.package).toSet().contains)
              .where((p) => p != 'com.linkedin.android')
              .take(store.hasPro ? 99 : kFreeAppLimit)
              .toSet();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _store.removeListener(_onStore);
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkA11y();
  }

  Map<String, bool> _perm = const {'usage': false, 'overlay': false};

  Future<void> _checkA11y() async {
    final on = await Native.isAccessibilityEnabled();
    final perm = await Native.lockPermissions();
    if (on) _store.markStep('perms');
    if (mounted) setState(() => (_a11y = on, _perm = perm));
    _checkOem();
  }

  Future<void> _checkOem() async {
    final i = await Native.oemInfo();
    if (mounted) {
      setState(() {
        _oem = i;
        _needsPhoneSetup = i['needsGuide'] == true;
      });
    }
  }

  void _go(int page) {
    FocusScope.of(context).unfocus();
    _pages.animateToPage(page, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  Future<void> _next() async {
    final store = context.store;
    switch (_page) {
      case 1:
        await Native.setLockedApps(_locked);
        if (_locked.isNotEmpty) await store.markStep('apps');
        // Sensible defaults (all changeable in Settings): 10 minutes per unlock, Buddy on, evening summary.
        await Native.setConfig(
          unlockMinutes: _unlockMin,
          reelsOn: _reels > 0,
          islandOn: _reels == 2,
          nudges: _nudges,
        );
      case 2:
        // For the evening summary and Buddy's alerts; Android 13+ asks, older versions just allow.
        if (_nudges > 0) await Native.requestNotificationPermission();
      case 3:
        await store.setInterests(_interests.toList());
      case 4:
        if (store.pro) return _finish();
    }
    _go(_page + 1);
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    await _store.ensureFreeTopic();
    await _store.setOnboarded();
  }

  bool _finishing = false;
  late final Store _store;

  void _onStore() {
    // Bought Pro on the plan page: nothing left to ask.
    if (_page >= 5 && _store.pro) _finish();
  }

  bool get _canContinue => switch (_page) {
        3 => _interests.isNotEmpty,
        _ => true,
      };

  String get _cta => switch (_page) {
        0 => 'Get started',
        1 => _locked.isEmpty ? 'Skip for now' : 'Lock ${_locked.length} app${_locked.length == 1 ? '' : 's'}',
        2 => _a11y ? 'Done' : 'I’ll do this later',
        3 => _interests.isEmpty ? 'Pick at least one' : 'Continue',
        4 => 'Let’s go',
        _ => 'Continue',
      };

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _page > 0) _go(_page - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: _page == 0
                    ? null
                    : Row(
                        children: [
                          IconButton(onPressed: () => _go(_page - 1), icon: const Icon(Icons.arrow_back_rounded)),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 24),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: _page / (_count - 1),
                                  minHeight: 6,
                                  backgroundColor: lf.border,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (p) => setState(() => _page = p),
                  children: [
                    _welcome(context),
                    _appsPage(context),
                    _permissionPage(context),
                    _interestsPage(context),
                    _readyPage(context),
                    _trialPage(context),
                  ],
                ),
              ),
              if (_page == 2 && !_a11y)
                // Skipping this step leaves an app that locks nothing, so turning it on is the main button.
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
                  child: Column(
                    children: [
                      FilledButton(
                        onPressed: Native.openAccessibilitySettings,
                        child: Text(_perm['overlay'] == true ? 'Allow step 2' : 'Allow step 1'),
                      ),
                      TextButton(
                        onPressed: _next,
                        child: Text('I’ll do this later', style: TextStyle(color: lf.muted)),
                      ),
                    ],
                  ),
                )
              else if (_page < 5)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: Column(
                  children: [
                    FilledButton(
                      onPressed: _canContinue ? _next : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_cta),
                          if (_page == 0) ...[const SizedBox(width: 8), const Icon(Icons.arrow_forward_rounded, size: 20)],
                        ],
                      ),
                    ),
                    if (_page == 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text('Better decisions. Less mindless scrolling.', style: TextStyle(color: lf.muted, fontSize: 13)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scroll(List<Widget> children) => ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 16), children: children);

  Widget _heading(BuildContext context, String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.tt.headlineMedium),
            const SizedBox(height: 8),
            Text(body, style: TextStyle(color: context.lf.muted, fontSize: 15, height: 1.4)),
          ],
        ),
      );

  Widget _welcome(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const LogoMark(size: 112),
              const SizedBox(height: 18),
              Text('LockFeed', style: context.tt.headlineLarge?.copyWith(fontSize: 42)),
              const SizedBox(height: 6),
              Text('Think. Solve. Unlock.', style: TextStyle(color: context.lf.muted, fontSize: 17)),
              const SizedBox(height: 36),
              const HeroArt(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _interestsPage(BuildContext context) {
    final cats = kCategories.where((c) => c.id != 'custom' && c.listed).toList();
    return _scroll([
      _heading(context, 'What do you love?', 'Pick at least one. Questions come from these topics, and you can change them anytime.'),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.25,
        children: [
          for (final c in cats)
            _InterestCard(
              category: c,
              selected: _interests.contains(c.id),
              pro: categoryNeedsPro(c.id) && !categoryFreeChoice(c.id) && !context.store.hasPro,
              freePick: categoryFreeChoice(c.id) && !context.store.hasPro,
              onTap: () async {
                final adding = !_interests.contains(c.id);
                if (adding && c.id == 'state' && _store.homeState == null) {
                  if (!context.mounted || !await pickState(context)) return;
                }
                if (!mounted) return;
                setState(() {
                  if (!adding) {
                    _interests.remove(c.id);
                    return;
                  }
                  // The free plan has one exam topic: picking another swaps it instead of looking "on" but unused.
                  if (categoryFreeChoice(c.id) && !_store.hasPro) {
                    _interests.removeWhere((id) => id != c.id && categoryFreeChoice(id));
                  }
                  _interests.add(c.id);
                });
                if (adding && c.id == 'lang' && context.mounted) pickLanguage(context);
              },
            ),
        ],
      ),
      const SizedBox(height: 12),
      Text(
        'Free plan: one exam topic of your choice (UPSC, State PSC, JEE, NEET or Coding). Pro unlocks them all.',
        style: TextStyle(color: context.lf.muted, fontSize: 13, height: 1.35),
      ),
      const SizedBox(height: 16),
      const DisclaimerLine(),
    ]);
  }

  /// Every choice that changes how the app feels, in plain words. Nothing is decided silently.
  Widget _readyPage(BuildContext context) {
    final lf = context.lf;
    final topics = kCategories.where((c) => _interests.contains(c.id)).map((c) => c.name).toList();
    final apps = _locked.length;
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TweenAnimationBuilder<double>(
                key: ValueKey('ready$_page'),
                tween: Tween(begin: 0.4, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                builder: (context, v, child) => Transform.scale(scale: v, child: child),
                child: const LockBuddy(mood: BuddyMood.proud, size: 130),
              ),
              const SizedBox(height: 18),
              Text('You’re ready!', textAlign: TextAlign.center, style: context.tt.headlineLarge),
              const SizedBox(height: 8),
              Text(
                'Next time a reel tempts you, you’ll get a little sharper instead. Small wins, every day. You’ve got this.',
                textAlign: TextAlign.center,
                style: TextStyle(color: lf.muted, fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 22),
              _FadeIn(
                delay: 250,
                child: Panel(
                  child: Column(
                    children: [
                      _ReadyLine(Icons.lock_rounded,
                          apps == 0 ? 'No apps locked yet (add them from Home)' : '$apps app${apps == 1 ? '' : 's'} will ask a question first'),
                      _ReadyLine(Icons.school_rounded,
                          topics.isEmpty ? 'Questions from popular topics' : 'Questions from ${topics.take(3).join(', ')}${topics.length > 3 ? ' and more' : ''}'),
                      _ReadyLine(Icons.timer_outlined,
                          _unlockMin == 0 ? 'A question every time you open them' : 'Then $_unlockMin minutes to use the app'),
                      if (_reels > 0) const _ReadyLine(Icons.slow_motion_video_rounded, 'Buddy tracks your scroll time'),
                      if (_strictness == 1) const _ReadyLine(Icons.lock_rounded, 'Strict mode: no skipping the question'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The last page: try Pro free for a month through Google Play (the usual way: Play sets up AutoPay and
  /// renews it until the user cancels), or carry on with the free plan.
  Widget _trialPage(BuildContext context) {
    final lf = context.lf;
    final billing = Billing.instance;
    const perks = [
      (Icons.hourglass_bottom_rounded, 'Daily time limits, Ultra lock and Bedtime strict'),
      (Icons.apps_rounded, 'Lock as many apps as you like'),
      (Icons.child_care_rounded, 'Kids mode: a question before your child’s games'),
      (Icons.school_rounded, 'Every topic: JEE, NEET, UPSC, State PSC, Coding and more'),
      (Icons.spa_rounded, 'Focus Detox and Ultra-strict modes'),
      (Icons.piano_rounded, 'Piano, ear training and the Focus test'),
    ];
    return ListenableBuilder(
      listenable: billing,
      builder: (context, _) {
        final canTrial = billing.ready && billing.offerAvailable(kFreeMonthOffer);
        final price = billing.regularPrice;
        return LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SuccessBurst(icon: Icons.card_giftcard_rounded, size: 90),
                  Text(canTrial ? 'Try Pro free for 1 month' : 'Get more with Pro',
                      textAlign: TextAlign.center, style: context.tt.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    canTrial
                        ? 'Free until ${fmtDay(DateTime.now().add(const Duration(days: kTrialDays)))}. Then $price/month, '
                            'renewing automatically. Cancel in Google Play before that date and you pay nothing.'
                        : 'Everything below for $price/month, cancel anytime.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: lf.muted, fontSize: 15, height: 1.35),
                  ),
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
                  const SizedBox(height: 18),
                  if (billing.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(billing.error!, style: TextStyle(color: lf.danger, fontSize: 13)),
                    ),
                  if (billing.pending)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Waiting for your payment app to confirm. You can continue; Pro switches on by itself when it’s done.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: lf.text, fontSize: 13, height: 1.35),
                      ),
                    ),
                  FilledButton(
                    onPressed: billing.busy || billing.pending
                        ? null
                        : canTrial
                            ? () => billing.buy(kFreeMonthOffer)
                            : () => openPro(context),
                    child: billing.busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: kInk))
                        : Text(canTrial ? 'Start my free month' : 'See Pro plans'),
                  ),
                  if (canTrial)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Google Play sets up the payment (UPI AutoPay or card). The first charge of $price is on '
                        '${fmtDay(DateTime.now().add(const Duration(days: kTrialDays)))}, then monthly until you cancel. '
                        'One free month per Google account.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: lf.muted, fontSize: 11.5, height: 1.35),
                      ),
                    ),
                  TextButton(
                    onPressed: _finish,
                    child: Text('Continue with the free plan', style: TextStyle(color: lf.muted)),
                  ),
                  Text(
                    'Free plan: $kFreeAppLimit locked apps and one exam topic of your choice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: lf.muted, fontSize: 12, height: 1.35),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _appsPage(BuildContext context) => AppPickerList(
        selected: _locked,
        limit: context.store.hasPro ? null : kFreeAppLimit,
        onLimit: () => openPro(context, reason: 'Free plan locks up to $kFreeAppLimit apps'),
        onChanged: (s) => setState(() => _locked = s),
        header: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: _heading(context, 'Which apps distract you?', 'These apps ask a question before they open.'),
        ),
      );

  Widget _permissionPage(BuildContext context) {
    final lf = context.lf;
    final xiaomi = _oem['xiaomi'] == true;
    var n = 0;
    return _scroll([
      _heading(context, 'Two quick switches', 'So LockFeed knows when a locked app opens, and can show the quiz on top.'),
      Panel(
        flat: true,
        color: lf.accentSoft,
        borderColor: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What LockFeed can see', style: context.tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const _Bullet('Which app is open and for how long, so it can show the quiz and your screen time.'),
            const _Bullet('Never what is on your screen: no messages, passwords, photos or typing. Nothing leaves your phone.'),
            const _Bullet('No Accessibility needed, so Google Pay and banking apps keep working.'),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SetupStep(
        n: ++n,
        title: 'Display over other apps',
        body: 'Find LockFeed in the list and switch on “Allow display over other apps”, so the quiz can appear in front of a locked app. Android warns that the app can see where you tap: LockFeed only uses this to draw the quiz.',
        done: _perm['overlay'] == true,
        button: _perm['overlay'] == true ? null : 'Open',
        onTap: Native.openOverlaySettings,
      ),
      SetupStep(
        n: ++n,
        title: 'Usage access',
        // Step 1 first: with it on, LockFeed comes back from Settings by itself after this one too.
        body: _perm['overlay'] == true || _perm['usage'] == true
            ? 'Switch on “Permit usage access” for LockFeed. LockFeed comes back by itself.'
            : 'Do step 1 first.',
        done: _perm['usage'] == true,
        button: _perm['usage'] == true || _perm['overlay'] != true ? null : 'Open',
        onTap: Native.openUsageAccess,
      ),
      // Every phone: Android puts apps it thinks are unused (LockFeed works without being opened) into
      // "Restricted" battery mode, and then the lock stops until LockFeed is opened again.
      SetupStep(
        n: ++n,
        title: 'Battery: Unrestricted',
        body: 'Set LockFeed’s battery use to “Unrestricted” (or “Not optimised”). Otherwise your phone can stop '
            'the lock overnight, and it only comes back when you open LockFeed.',
        done: _oem['batteryOk'] == true,
        button: _oem['batteryOk'] == true ? null : 'Open',
        onTap: () => Native.openOem('battery'),
      ),
      if (_needsPhoneSetup) ...[
        if (xiaomi)
          SetupStep(
            n: ++n,
            title: 'Allow pop-up windows',
            body: 'Other permissions: “Display pop-up windows while running in the background”.',
            done: _oem['popupAllowed'] == true,
            button: _oem['popupAllowed'] == true ? null : 'Open',
            onTap: () => Native.openOem('popup'),
          ),
        SetupStep(
          n: ++n,
          title: 'Allow Autostart',
          body: 'So your phone doesn’t switch the lock off in the background.',
          done: _oem['autostartAllowed'] == true,
          button: _oem['autostartAllowed'] == true ? null : 'Open',
          onTap: () => Native.openOem('autostart'),
        ),
        SetupStep(
          n: ++n,
          title: 'Lock LockFeed in Recents',
          body: 'Open Recents, then long-press LockFeed (or pull it down) and tap the lock icon. '
              'Otherwise “Clear all” stops the lock until you open LockFeed again.',
        ),
      ],
      if (_a11y) ...[
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: () => openPreview(context, const AppInfo('com.instagram.android', 'Instagram')),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Try the quiz now'),
        ),
      ],
    ]);
  }
}

class _InterestCard extends StatelessWidget {
  const _InterestCard({required this.category, required this.selected, required this.onTap, this.pro = false, this.freePick = false});
  final QuizCategory category;
  final bool selected;
  final bool pro;

  /// An exam topic the free plan includes one of.
  final bool freePick;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: selected ? [BoxShadow(color: cs.primary.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 4))] : null,
      ),
      child: Panel(
        onTap: onTap,
        borderColor: selected ? cs.primary : null,
        color: selected ? context.lf.accentSoft : null,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryBadge(category, size: 36),
                const Spacer(),
                if (pro) const ProBadge(small: true),
                if (freePick)
                  Text('1 free', style: TextStyle(color: context.lf.success, fontSize: 11.5, fontWeight: FontWeight.w700)),
                AnimatedScale(
                  scale: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(Icons.check_circle_rounded, color: cs.primary, size: 22),
                ),
              ],
            ),
            const Spacer(),
            Text(category.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(category.subtitle,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: context.lf.muted)),
          ],
        ),
      ),
    );
  }
}

class DifficultyPicker extends StatelessWidget {
  const DifficultyPicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<int>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: context.lf.border),
      ),
      segments: const [
        ButtonSegment(value: 0, label: Text('Mixed')),
        ButtonSegment(value: 1, label: Text('Easy')),
        ButtonSegment(value: 2, label: Text('Medium')),
        ButtonSegment(value: 3, label: Text('Hard')),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 7, right: 10),
              child: Container(width: 6, height: 6, decoration: BoxDecoration(color: context.cs.primary, shape: BoxShape.circle)),
            ),
            Expanded(child: Text(text, style: const TextStyle(height: 1.35))),
          ],
        ),
      );
}

/// Open the gate UI inside the app without unlocking anything.
Future<void> openPreview(BuildContext context, AppInfo app) {
  final scope = AppScope.of(context);
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) => GateFlow(
        app: app,
        store: scope.store,
        bank: scope.bank,
        demo: true,
        onClose: (_) => Navigator.of(ctx).pop(),
      ),
    ),
  );
}

/// Step-by-step help, since the Accessibility menu differs across phone brands. The explanation scrolls
/// and the buttons stay at the bottom, so "Open Settings" is always reachable, even on small phones.
Future<void> showA11yGuide(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Turn on LockFeed', style: sheet.tt.titleLarge),
            const SizedBox(height: 8),
            Text('Two switches, about 30 seconds. No Accessibility, so Google Pay keeps working.',
                style: TextStyle(color: sheet.lf.muted, height: 1.4)),
            const SizedBox(height: 14),
            const _Step(1, 'Display over other apps: find LockFeed in the list and switch it on.'),
            const _Step(2, 'Usage access: switch on “Permit usage access” for LockFeed.'),
            const _Step(3, 'Come back to LockFeed. It starts by itself.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                Navigator.pop(sheet);
                Native.openAccessibilitySettings();
              },
              child: const Text('Open the next switch'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step(this.n, this.text);
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: context.lf.accentSoft,
              child: Text('$n', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.cs.primary)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(height: 1.35))),
          ],
        ),
      );
}

class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset('assets/brand/logo.png', width: size, height: size, filterQuality: FilterQuality.medium);
  }
}

/// Illustration from the template: a head with a brain and floating topic icons.
class HeroArt extends StatelessWidget {
  const HeroArt({super.key});

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final c = context.cs.primary;
    Widget bubble(IconData i, Color col, {double s = 36}) => Container(
          width: s,
          height: s,
          decoration: BoxDecoration(color: col.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(s * 0.3)),
          child: Icon(i, color: col, size: s * 0.55),
        );
    return SizedBox(
      width: 260,
      height: 210,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 168,
            height: 168,
            decoration: BoxDecoration(shape: BoxShape.circle, color: lf.accentSoft),
          ),
          Icon(Icons.psychology_rounded, size: 120, color: c.withValues(alpha: 0.85)),
          Positioned(
            top: 92,
            left: 118,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: lf.text, shape: BoxShape.circle),
              child: Icon(Icons.lock_rounded, size: 16, color: lf.bg),
            ),
          ),
          Positioned(top: 0, left: 112, child: Text('♞', style: TextStyle(fontFamily: 'ChessPieces', fontSize: 30, color: c))),
          Positioned(top: 26, right: 12, child: bubble(Icons.lightbulb_outline_rounded, lf.warm)),
          Positioned(top: 34, left: 18, child: bubble(Icons.edit_note_rounded, c, s: 30)),
          Positioned(bottom: 40, left: 4, child: bubble(Icons.bar_chart_rounded, lf.success)),
          Positioned(bottom: 30, right: 22, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: lf.success.withValues(alpha: 0.5), shape: BoxShape.circle))),
          Positioned(top: 100, right: 2, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: c.withValues(alpha: 0.4), shape: BoxShape.circle))),
        ],
      ),
    );
  }
}

class _FadeIn extends StatefulWidget {
  const _FadeIn({required this.child, this.delay = 0});
  final Widget child;
  final int delay;

  @override
  State<_FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<_FadeIn> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(curve),
        child: widget.child,
      ),
    );
  }
}

class _ReadyLine extends StatelessWidget {
  const _ReadyLine(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: context.lf.success),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3))),
          ],
        ),
      );
}
