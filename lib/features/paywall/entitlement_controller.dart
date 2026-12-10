import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AuraPlan {
  monthly('Monthly', '\$8.99 / mo', 'Flexible monthly billing', '\$rc_monthly'),
  annual('Annual', '\$49.99 / yr', '7-day free trial • Save 53%', '\$rc_annual'),
  lifetime('Lifetime', '\$129.99', 'One-time unlock forever', '\$rc_lifetime');

  const AuraPlan(
    this.title,
    this.priceLabel,
    this.subtitle,
    this.rcPackageId,
  );
  final String title;
  final String priceLabel;
  final String subtitle;
  final String rcPackageId;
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
/// production while local demo billing works in dev builds & tests.
abstract class BillingGateway {
  Future<bool> purchase(AuraPlan plan);
  Future<AuraPlan?> restore();
}

class LocalDemoBillingGateway implements BillingGateway {
  @override
  Future<bool> purchase(AuraPlan plan) async => true;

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
      return true;
    }
    state = state.copyWith(isRestoring: false);
    return state.isAuraPlus;
  }
}
