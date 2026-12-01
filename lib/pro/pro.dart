import 'dart:math';

/// Play Console → Monetize → Subscriptions. Create one subscription with this product ID,
/// a monthly auto-renewing base plan at ₹49, and the three offers below (eligibility:
/// "New customer acquisition", phase: 1 month at the offer price). Ineligible users don't get
/// the offer from Play, and the paywall falls back to the regular price.
const kProProductId = 'lockfeed_pro';
const kProBasePlanId = 'monthly';

/// Optional second base plan on the same subscription: yearly, no offers. The paywall shows it
/// only when Google Play returns it.
const kAnnualBasePlanId = 'annual';
const kRegularPrice = '₹49';

class GiftOffer {
  const GiftOffer(this.key, this.offerId, this.title, this.firstMonth, this.weight);

  /// Stored in prefs ('trial', '29', '39').
  final String key;

  /// Offer ID in Play Console.
  final String offerId;
  final String title;
  final String firstMonth;

  /// Relative odds in the gift box draw. Draws are genuinely random.
  final int weight;
}

/// Google Play free-trial offer: 1 month free, then the regular price. Play allows it once
/// per Google account, so reinstalling the app can't reuse it.
const kFreeMonthOffer = GiftOffer('trial', 'free-first-month', 'First month FREE', '₹0', 0);

/// Scratch card prizes. Each is a real Play offer (eligibility: new customer acquisition).
const kGiftOffers = [
  GiftOffer('29', 'first-month-29', 'First month just ₹29', '₹29', 20),
  GiftOffer('39', 'first-month-39', 'First month just ₹39', '₹39', 40),
];

/// Weight of "Better luck next time" in the same draw (out of 100 with the prizes above).
const kNoPrizeWeight = 40;

/// Stored as the scratch result when the card had no prize. A new card comes with the next
/// "30 right answers" nudge.
const kNoPrizeKey = 'none';

/// Null for "no prize" and for old results whose offer no longer exists (e.g. the retired '49').
GiftOffer? giftByKey(String? key) {
  for (final g in kGiftOffers) {
    if (g.key == key) return g;
  }
  return null;
}

/// Genuinely random draw: a prize or null ("Better luck next time"). [from] limits it to offers
/// Google Play will really give this account, so a prize is never shown that checkout can't
/// honour; an offer Play doesn't have simply isn't in the draw.
GiftOffer? drawGift([Random? rng, List<GiftOffer>? from]) {
  final pool = from ?? kGiftOffers;
  final r = rng ?? Random.secure();
  final total = pool.fold<int>(kNoPrizeWeight, (a, g) => a + g.weight);
  var roll = r.nextInt(total);
  for (final g in pool) {
    if (roll < g.weight) return g;
    roll -= g.weight;
  }
  return null;
}

/// "₹40" from Play's "₹40.00"; falls back to the configured price when Play has none.
String giftPrice(GiftOffer g, String? fromPlay) =>
    fromPlay == null ? g.firstMonth : fromPlay.replaceAll(RegExp(r'\.00$'), '');

/// "₹29: 1 in 5 · ₹39: 2 in 5 · No prize: 2 in 5", from the weights, shown under every card.
/// [price] gives the label for each prize (Play's real price on the paywall). [from] must be the
/// same list the draw uses, so the odds shown are the real odds.
String giftOddsLine([String Function(GiftOffer)? price, List<GiftOffer>? from]) {
  final pool = from ?? kGiftOffers;
  final total = pool.fold<int>(kNoPrizeWeight, (a, g) => a + g.weight);
  String odds(int w) {
    final g = _gcd(w, total);
    return '${w ~/ g} in ${total ~/ g}';
  }

  return [
    for (final g in pool) '${price?.call(g) ?? g.firstMonth}: ${odds(g.weight)}',
    'No prize: ${odds(kNoPrizeWeight)}',
  ].join(' · ');
}

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

/// Free month length. License testers get 5-minute periods, so the day counter is only shown
/// for real (non-tester) purchases.
const kTrialDays = 30;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "29 Nov" (used for charge dates, so people always know when money will be taken).
String fmtDay(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// How many apps a free user can lock.
const kFreeAppLimit = 3;

/// After Pro ends, every lock keeps working this long while the user picks which apps to keep.
const kGraceDays = 3;

/// Topics that need Pro. Everything else stays free.
const kProCategories = {'upsc', 'state', 'jee', 'neet', 'tech', 'music', 'piano', 'focus', 'custom', 'kids'};

bool categoryNeedsPro(String id) => kProCategories.contains(id);

/// Free users keep ONE of these (their choice). The other Pro topics stay Pro-only.
const kFreeChoiceCategories = {'upsc', 'state', 'jee', 'neet', 'tech'};
bool categoryFreeChoice(String id) => kFreeChoiceCategories.contains(id);

/// How long a free user must wait before switching their free topic.
const kFreeTopicSwitchDays = 7;

/// Shown on the paywall: (title, free, pro). null = not included.
const kPlanRows = <(String, String?, String)>[
  ('Locked apps', 'Up to 3', 'Unlimited'),
  ('Daily time limits', null, 'Per app. Locked for the day when time is up'),
  ('Kids mode', null, 'Picture and Hindi questions, own timer, PIN lock'),
  ('Ultra lock', null, 'Pick a time. Apps stay closed, no way out'),
  ('Bedtime strict', null, 'No free pass from 11 pm to 6 am'),
  ('Topics', 'Chess, Path, GK, Maths, Reasoning, English, Science, Geography + 1 exam topic of your choice', 'All 17, incl. UPSC, State PSC, JEE, NEET, Coding'),
  ('Piano & Ear training', null, 'Play real notes and melodies'),
  ('Focus test (Stroop)', null, 'Train attention in seconds'),
  ('Focus Detox mode', null, 'Block apps for hours, no excuses'),
  ('Ultra-strict mode', null, 'No free pass, 2 right in a row'),
  ('Insights about your habits', null, 'What Buddy noticed, every day'),
  ('Charts, history & per-app stats', 'Today only', '30 days'),
  ('Mock tests', null, 'Timed 20-question tests with a score'),
  ('Your own questions', null, 'Write unlimited flashcards'),
  ('Whole-phone detox', null, 'Only calls, messages & camera work'),
];
