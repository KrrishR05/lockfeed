import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../data/store.dart';
import 'lifecycle.dart';
import 'pro.dart';

/// Google Play Billing for LockFeed Pro. Lives in the main isolate; the gate isolate only
/// reads `Store.pro`, which this keeps in sync with Google Play.
class Billing extends ChangeNotifier {
  Billing._();
  static final instance = Billing._();

  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  Store? _store;

  bool available = false;
  bool loading = true;
  bool busy = false;

  /// A purchase is waiting for the payment app to confirm (for example a UPI AutoPay approval).
  bool pending = false;
  String? error;

  /// One entry per base plan / offer of the subscription.
  List<GooglePlayProductDetails> _plans = [];

  /// Which offer the in-flight purchase is for, so Pro can show "free month" etc. afterwards.
  String _buyingVia = 'regular';

  /// Play said "no active subscription" this many times in a row (a single empty answer can be
  /// a network hiccup and must never take Pro away).
  int _misses = 0;
  DateTime? _lastMiss;

  Future<void> init(Store store) async {
    if (_store != null) return;
    _store = store;
    _sub = _iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
      error = 'Purchase failed. Please try again.';
      busy = false;
      notifyListeners();
    });
    try {
      available = await _iap.isAvailable();
      if (available) {
        final r = await _iap.queryProductDetails({kProProductId});
        _plans = r.productDetails.whereType<GooglePlayProductDetails>().toList();
        await refreshEntitlement();
      }
    } catch (_) {
      available = false;
    }
    loading = false;
    notifyListeners();
  }

  bool get ready => available && _plans.isNotEmpty;

  SubscriptionOfferDetailsWrapper? _offer(GooglePlayProductDetails p) =>
      p.productDetails.subscriptionOfferDetails?[p.subscriptionIndex ?? 0];

  /// Pinned to a base plan, because the monthly and yearly plans both have a "no offer" entry.
  GooglePlayProductDetails? _planFor(String? offerId, {String base = kProBasePlanId}) {
    for (final p in _plans) {
      final o = _offer(p);
      if (o == null || o.basePlanId != base) continue;
      if (offerId == null ? o.offerId == null : o.offerId == offerId) return p;
    }
    return null;
  }

  GooglePlayProductDetails? get _annual => _planFor(null, base: kAnnualBasePlanId);

  /// Is the yearly plan set up in Google Play?
  bool get annualAvailable => _annual != null;

  /// Yearly price from Play (e.g. "₹599.00"), or null.
  String? get annualPrice {
    final o = _annual == null ? null : _offer(_annual!);
    return o == null || o.pricingPhases.isEmpty ? null : o.pricingPhases.last.formattedPrice;
  }

  /// How much cheaper the year is than twelve months, in whole percent (null when unknown or not cheaper).
  int? get annualSavePercent {
    final a = _annual == null ? null : _offer(_annual!);
    final m = _planFor(null) == null ? null : _offer(_planFor(null)!);
    if (a == null || m == null || a.pricingPhases.isEmpty || m.pricingPhases.isEmpty) return null;
    final year = a.pricingPhases.last.priceAmountMicros;
    final months = m.pricingPhases.last.priceAmountMicros * 12;
    if (months <= 0 || year >= months) return null;
    return ((months - year) * 100 / months).round();
  }

  /// Start the yearly purchase.
  Future<void> buyAnnual() async {
    final plan = _annual;
    if (plan == null) {
      error = 'The yearly plan isn’t available yet. Please try again later.';
      notifyListeners();
      return;
    }
    await _start(plan, 'annual');
  }

  /// Regular monthly price from Play (falls back to the configured ₹49).
  String get regularPrice {
    final base = _planFor(null);
    final o = base == null ? null : _offer(base);
    return o == null || o.pricingPhases.isEmpty ? kRegularPrice : o.pricingPhases.last.formattedPrice;
  }

  /// Is this offer configured AND is this Google account eligible for it? Play only returns
  /// offers the account can actually use, so this is the source of truth.
  bool offerAvailable(GiftOffer g) => _planFor(g.offerId) != null;

  /// The price Play will charge in the offer's first phase (e.g. "₹49.00", "Free"), or null.
  String? offerPrice(GiftOffer g) {
    final p = _planFor(g.offerId);
    final o = p == null ? null : _offer(p);
    if (o == null || o.pricingPhases.isEmpty) return null;
    final first = o.pricingPhases.first;
    return first.priceAmountMicros == 0 ? 'Free' : first.formattedPrice;
  }

  /// Start the purchase for exactly [gift]'s offer (or the regular plan when null). Never
  /// silently swaps in a different price: callers check [offerAvailable] first.
  Future<void> buy(GiftOffer? gift) async {
    final plan = gift == null ? _planFor(null) : _planFor(gift.offerId);
    if (plan == null) {
      error = 'Pro isn’t available yet. Please try again later.';
      notifyListeners();
      return;
    }
    await _start(plan, gift?.key ?? 'regular');
  }

  Future<void> _start(GooglePlayProductDetails plan, String via) async {
    error = null;
    busy = true;
    _buyingVia = via;
    notifyListeners();
    try {
      final started = await _iap.buyNonConsumable(
        purchaseParam: GooglePlayPurchaseParam(productDetails: plan, offerToken: _offer(plan)?.offerIdToken),
      );
      // Play can refuse to open its sheet without ever reporting on the purchase stream.
      if (!started) throw StateError('not started');
    } catch (_) {
      busy = false;
      error = 'Couldn’t start the purchase.';
      notifyListeners();
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID != kProProductId) continue;
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          pending = false;
          await _grant(p);
        case PurchaseStatus.error:
          pending = false;
          error = 'Purchase failed. Please try again.';
        case PurchaseStatus.canceled:
          pending = false;
        case PurchaseStatus.pending:
          pending = true;
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
    busy = false;
    notifyListeners();
  }

  Future<void> _grant(PurchaseDetails p) async {
    final store = _store;
    if (store == null) return;
    int? since;
    bool? renews;
    if (p is GooglePlayPurchaseDetails) {
      since = p.billingClientPurchase.purchaseTime;
      renews = p.billingClientPurchase.isAutoRenewing;
    }
    final wasPro = store.pro;
    // Keep how it started if we already know (a restore/refresh doesn't know which offer it was).
    final via = (p.status == PurchaseStatus.purchased) ? _buyingVia : (store.proVia.isEmpty ? 'regular' : store.proVia);
    await store.setPro(true, since: since, via: via, renews: renews);
    _misses = 0;
    if (!wasPro) await ProLifecycle.started(store);
  }

  /// Ask Play which subscriptions are active right now and update Pro accordingly.
  Future<void> refreshEntitlement() async {
    if (!available) return;
    try {
      final addition = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final r = await addition.queryPastPurchases();
      if (r.error != null) return;
      final store = _store;
      if (store == null) return;
      // Only a completed purchase counts: pending (e.g. slow payment methods) is not Pro yet.
      final mine = r.pastPurchases.where((p) =>
          p.productID == kProProductId && (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored));
      if (mine.isNotEmpty) {
        _misses = 0;
        final p = mine.first;
        // Play refunds a purchase that is never acknowledged, so acknowledge a restored one too.
        if (p.pendingCompletePurchase) {
          try {
            await _iap.completePurchase(p);
          } catch (e) {
            // Best effort: the app works without it.
            debugPrint('LockFeed: acknowledge purchase failed: $e');
          }
        }
        if (!store.pro) {
          await _grant(p);
        } else if (store.proRenews != p.billingClientPurchase.isAutoRenewing) {
          await store.setPro(true, renews: p.billingClientPurchase.isAutoRenewing);
        }
        return;
      }
      if (!store.pro) return;
      // Empty answer while Pro: believe it only when it repeats on a later check.
      final now = DateTime.now();
      if (_lastMiss == null || now.difference(_lastMiss!).inSeconds > 60) {
        _misses++;
        _lastMiss = now;
      }
      if (_misses < 2) return;
      await store.setPro(false);
      await ProLifecycle.ended(store, trial: store.onFreeTrial);
    } catch (e) {
      // Best effort: the app works without it.
      debugPrint('LockFeed: entitlement refresh failed: $e');
    }
  }

  Future<void> restore() async {
    await refreshEntitlement();
    try {
      await _iap.restorePurchases();
    } catch (e) {
      // Best effort: the app works without it.
      debugPrint('LockFeed: restore purchases failed: $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
