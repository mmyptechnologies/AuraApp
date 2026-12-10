# iOS Setup Guide: RevenueCat, HealthKit & WidgetKit / Live Activities

All Dart logic and native Swift widget code are already in place. When opening `ios/Runner.xcworkspace` in **Xcode on macOS**, complete these final Apple capability steps:

1. **HealthKit Capability**
   - Select the `Runner` target → **Signing & Capabilities** → `+ Capability` → **HealthKit**.
   - `NSHealthShareUsageDescription` is already configured in [Info.plist](file:///c:/Projects/Aura/ios/Runner/Info.plist).

2. **WidgetKit & Dynamic Island Extension**
   - In Xcode: **File → New → Target → Widget Extension** (`AuraWidgets`).
   - Replace the generated Swift file with [AuraWidgets.swift](file:///c:/Projects/Aura/ios/AuraWidgets/AuraWidgets.swift).
   - Enable **App Groups** (`group.com.aura.mindbodybalance.widgets`) on **both** `Runner` and `AuraWidgets`.
   - In `Runner`'s `Info.plist`, add `NSSupportsLiveActivities = YES` if enabling Dynamic Island sessions.

3. **RevenueCat Production Keys**
   - Pass your RevenueCat public SDK keys at build/run time:
     ```bash
     flutter build ipa \
       --dart-define=REVENUECAT_IOS_KEY=appl_your_key_here
     flutter build appbundle \
       --dart-define=REVENUECAT_ANDROID_KEY=goog_your_key_here
     ```
   - Configure entitlement ID **`plus`** and standard packages (`$rc_monthly`, `$rc_annual`, `$rc_lifetime`) in the RevenueCat dashboard.
