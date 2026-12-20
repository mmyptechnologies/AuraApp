import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AuraPlan {
  monthly('Monthly', 'Flexible monthly billing', '\$rc_monthly'),
  annual('Annual', 'Best value annual plan', '\$rc_annual'),
  lifetime('Lifetime', 'One-time unlock forever', '\$rc_lifetime');

  const AuraPlan(
    this.title,
    this.subtitle,
    this.rcPackageId,
  );
  final String title;
  final String subtitle;
  final String rcPackageId;
}

class LocalizedPlanOffer {
  const LocalizedPlanOffer({
    required this.plan,
    required this.priceString,
    this.hasFreeTrial = false,
    this.trialDays = 0,
  });

  final AuraPlan plan;
  final String priceString;
  final bool hasFreeTrial;
  final int trialDays;
}

class EntitlementState {
  const EntitlementState({
    required this.isAuraPlus,
    required this.activePlan,
    required this.isRestoring,
  });

  final bool isAuraPlus;
  final AuraPlan? activePlan;
  final bool isRestoring;

  EntitlementState copyWith({
    bool? isAuraPlus,
    AuraPlan? activePlan,
    bool clearPlan = false,
    bool? isRestoring,
  }) {
    return EntitlementState(
      isAuraPlus: isAuraPlus ?? this.isAuraPlus,
      activePlan: clearPlan ? null : (activePlan ?? this.activePlan),
      isRestoring: isRestoring ?? this.isRestoring,
    );
  }
}

/// Abstract billing gateway so RevenueCat (`purchases_flutter`) works in
/// production with real localized Play/App Store pricing and terms.
abstract class BillingGateway {
  Future<Map<AuraPlan, LocalizedPlanOffer>> fetchOffers();
  Future<bool> purchase(AuraPlan plan);
  Future<AuraPlan?> restore();
}

class LocalDemoBillingGateway implements BillingGateway {
  @override
  Future<Map<AuraPlan, LocalizedPlanOffer>> fetchOffers() async => const {};

  @override
  Future<bool> purchase(AuraPlan plan) async => false;

  @override
  Future<AuraPlan?> restore() async => null;
}

class RevenueCatBillingGateway implements BillingGateway {
  RevenueCatBillingGateway(this.apiKey);

  final String apiKey;
  bool _configured = false;
  static const String _entitlementId = 'plus';

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await Purchases.configure(PurchasesConfiguration(apiKey));
    _configured = true;
  }

  @override
  Future<Map<AuraPlan, LocalizedPlanOffer>> fetchOffers() async {
    try {
      await _ensureConfigured();
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current == null) return const {};

      final map = <AuraPlan, LocalizedPlanOffer>{};
      for (final plan in AuraPlan.values) {
        final pkg = current.availablePackages
            .where((p) => p.identifier == plan.rcPackageId)
            .firstOrNull;
        if (pkg == null) continue;
        final intro = pkg.storeProduct.introductoryPrice;
        final isFreeTrial = intro != null && intro.price == 0;
        final trialDays = isFreeTrial
            ? switch (intro.periodUnit) {
                PeriodUnit.day => intro.periodNumberOfUnits,
                PeriodUnit.week => intro.periodNumberOfUnits * 7,
                PeriodUnit.month => intro.periodNumberOfUnits * 30,
                PeriodUnit.year => intro.periodNumberOfUnits * 365,
                PeriodUnit.unknown => 0,
              }
            : 0;
        map[plan] = LocalizedPlanOffer(
          plan: plan,
          priceString: pkg.storeProduct.priceString,
          hasFreeTrial: isFreeTrial && trialDays > 0,
          trialDays: trialDays,
        );
      }
      return map;
    } catch (e) {
      debugPrint('RevenueCat fetchOffers failed: $e');
      return const {};
    }
  }

  @override
  Future<bool> purchase(AuraPlan plan) async {
    try {
      await _ensureConfigured();
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current == null) return false;

      final pkg = current.availablePackages
          .where((p) => p.identifier == plan.rcPackageId)
          .firstOrNull;
      if (pkg == null) return false;

      final result = await Purchases.purchase(PurchaseParams.package(pkg));
      return result.customerInfo.entitlements.active.containsKey(_entitlementId);
    } catch (e) {
      debugPrint('RevenueCat purchase cancelled/failed: $e');
      return false;
    }
  }

  @override
  Future<AuraPlan?> restore() async {
    try {
      await _ensureConfigured();
      final info = await Purchases.restorePurchases();
      if (info.entitlements.active.containsKey(_entitlementId)) {
        return AuraPlan.annual;
      }
    } catch (e) {
      debugPrint('RevenueCat restore failed: $e');
    }
    return null;
  }
}

const String _rcIosKey = String.fromEnvironment('REVENUECAT_IOS_KEY');
const String _rcAndroidKey = String.fromEnvironment('REVENUECAT_ANDROID_KEY');

/// True only when live RevenueCat store keys are compiled in.
/// When false, all Aura features are unlocked free with no subscription paywall
/// so store builds never display hardcoded/demo prices or fake trial terms.
final billingConfiguredProvider = Provider<bool>((ref) {
  if (kIsWeb) return false;
  if (Platform.isIOS) return _rcIosKey.isNotEmpty;
  if (Platform.isAndroid) return _rcAndroidKey.isNotEmpty;
  return false;
});

final billingGatewayProvider = Provider<BillingGateway>((ref) {
  if (!kIsWeb && Platform.isIOS && _rcIosKey.isNotEmpty) {
    return RevenueCatBillingGateway(_rcIosKey);
  }
  if (!kIsWeb && Platform.isAndroid && _rcAndroidKey.isNotEmpty) {
    return RevenueCatBillingGateway(_rcAndroidKey);
  }
  return LocalDemoBillingGateway();
});

final entitlementProvider =
    NotifierProvider<EntitlementController, EntitlementState>(
  EntitlementController.new,
);

class EntitlementController extends Notifier<EntitlementState> {
  static const _kPlusKey = 'aura_plus_unlocked';
  static const _kPlanKey = 'aura_plus_plan';

  @override
  EntitlementState build() {
    final billingEnabled = ref.watch(billingConfiguredProvider);
    if (!billingEnabled) {
      return const EntitlementState(
        isAuraPlus: true,
        activePlan: null,
        isRestoring: false,
      );
    }
    unawaited(_hydrate());
    return const EntitlementState(
      isAuraPlus: false,
      activePlan: null,
      isRestoring: false,
    );
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final unlocked = prefs.getBool(_kPlusKey) ?? false;
      final planName = prefs.getString(_kPlanKey);
      final plan = AuraPlan.values
          .where((p) => p.name == planName)
          .cast<AuraPlan?>()
          .firstOrNull;
      state = state.copyWith(isAuraPlus: unlocked, activePlan: plan);
    } catch (_) {}
  }

  Future<bool> purchasePlan(AuraPlan plan) async {
    final gateway = ref.read(billingGatewayProvider);
    final ok = await gateway.purchase(plan);
    if (ok) {
      state = state.copyWith(isAuraPlus: true, activePlan: plan);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_kPlusKey, true);
        await prefs.setString(_kPlanKey, plan.name);
      } catch (_) {}
    }
    return ok;
  }

  Future<bool> restorePurchases() async {
    state = state.copyWith(isRestoring: true);
    final gateway = ref.read(billingGatewayProvider);
    final restored = await gateway.restore();
    if (restored != null) {
      state = state.copyWith(
        isAuraPlus: true,
        activePlan: restored,
        isRestoring: false,
      );
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_kPlusKey, true);
        await prefs.setString(_kPlanKey, restored.name);
      } catch (_) {}
      return true;
    }
    state = state.copyWith(isRestoring: false);
    return state.isAuraPlus;
  }
}
