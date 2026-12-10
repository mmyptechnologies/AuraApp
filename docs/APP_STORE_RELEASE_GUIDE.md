# Apple App Store Release Guide — **AURA : Mind Body Balance**

> **Bundle ID:** `com.aura.mindbodybalance`  
> **App Name:** `AURA : Mind Body Balance` (24 / 30 characters)  
> **Privacy Policy URL:** `https://aura-mind-body-2026.web.app`

---

## 1. Apple Developer & App Store Connect Setup
1. **App ID (`developer.apple.com/account/resources/identifiers`)**:
   - Register App ID `com.aura.mindbodybalance` and enable **HealthKit** (matching [Runner.entitlements](file:///c:/Projects/Aura/ios/Runner/Runner.entitlements)).
2. **Distribution Certificate & Provisioning Profile**:
   - Create an **Apple Distribution** certificate (export `.p12` with password).
   - Create an **App Store** provisioning profile for `com.aura.mindbodybalance`.
3. **App Store Connect (`appstoreconnect.apple.com`)**:
   - Create new iOS App `AURA : Mind Body Balance` with Bundle ID `com.aura.mindbodybalance`.
   - Generate an **App Store Connect API Key** (`Users and Access → Integrations → App Store Connect API`, role **App Manager** or **Admin**), download `AuthKey_<KEY_ID>.p8`, and note the **Key ID** and **Issuer ID**.

---

## 2. GitHub Repository Secrets (for `.github/workflows/ios-appstore.yml`)
Add these secrets under **Settings → Secrets and variables → Actions**:
- `APPLE_TEAM_ID`: Your 10-character Apple Developer Team ID
- `IOS_DISTRIBUTION_CERT_BASE64`: Base64-encoded `.p12` file
- `IOS_DISTRIBUTION_CERT_PASSWORD`: Password for the `.p12`
- `IOS_PROVISION_PROFILE_BASE64`: Base64-encoded `.mobileprovision` file
- `RUNNER_KEYCHAIN_PASSWORD`: Any random temporary password for the CI keychain
- `APP_STORE_CONNECT_KEY_ID`: API Key ID
- `APP_STORE_CONNECT_ISSUER_ID`: API Issuer ID
- `APP_STORE_CONNECT_API_KEY_BASE64`: Base64-encoded `AuthKey_*.p8`
- `REVENUECAT_IOS_KEY` *(optional until billing is live)*: Public `appl_...` RevenueCat key

Then run **Actions → iOS App Store Release → Run workflow** to build and upload the signed `.ipa` to TestFlight / App Store Connect.
