# Google Play Store Release Guide — **AURA : Mind Body Balance**

> **App Title:** `AURA : Mind Body Balance` (24 / 30 characters)  
> **Package ID (`applicationId`):** `com.aura.mindbodybalance`

---

## 1. Accept Android SDK Licenses (One-Time on Windows)
```powershell
flutter doctor --android-licenses
```

## 2. Generate Your Play Store Upload Keystore
Run once from `c:\Projects\Aura\android` (and back up `aura-upload-key.jks` safely—never commit it to Git):
```powershell
keytool -genkey -v -keystore android\aura-upload-key.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias aura-upload
```
Then copy `android/key.properties.example` → `android/key.properties` and enter your passwords.

## 3. Build the Signed Release App Bundle (`.aab`)
```powershell
flutter build appbundle --release --dart-define=REVENUECAT_ANDROID_KEY=goog_your_key_here
```
Output file to upload:
`build/app/outputs/bundle/release/app-release.aab`

---

## 4. Play Store Listing Copy & Assets

- **App Name:** `AURA : Mind Body Balance`
- **Short Description (80 chars):**
  `Adaptive generative soundscapes for deep focus, calm relaxation & restful sleep.`
- **Full Description:**
  > **AURA : Mind Body Balance** creates personalized, real-time generative soundscapes that adapt to your daily rhythm.
  >
  > Unlike static playlists or repetitive loops, Aura synthesizes harmonious, zero-repetition audio locally on your device—so it works seamlessly offline.
  >
  > **Key Features**
  > • **Focus, Sleep & Relax:** Science-informed sound environments designed for deep work, calming down, and winding down for rest.
  > • **Circadian & Ultradian Alignment:** Sound intensity and tone gently adapt throughout the day to match natural energy curves.
  > • **Study, Recovery & Move (Aura Plus):** Cadence-responsive movement soundscapes, calm study beds, and nervous-system reset sessions.
  > • **Colored Noise & Nature Layers (Aura Plus):** Blend Pink, Brown, White, Grey, Blue, and Violet noise with Rain, Wind, or Ocean swells.
  > • **Smart Alarm & Fade Timers:** Fall asleep to a smooth fade-out timer and wake up to a gradual acoustic ramp.
  > • **Spatial Orbit & Health Connect:** Optional 360° stereo orbit and heart-rate pacing.
- **Ready-to-Upload Graphics & Screenshots:**
  - App Icon (`512×512`): `store_assets/play_store_icon_512.png`
  - Feature Graphic (`1024×500`): `store_assets/feature_graphic_1024x500.png`
  - Phone Screenshots (`1080×1920`):
    - `store_assets/screenshots/01_focus_player.png`
    - `store_assets/screenshots/02_sound_layers.png`
    - `store_assets/screenshots/03_circadian_insights.png`
    - `store_assets/screenshots/04_smart_alarm.png`
- **Live Privacy Policy URL:** `https://aura-mind-body-2026.web.app`

---

## 5. Required Play Console Declarations
1. **App Content → Privacy Policy:** Host a public HTTPS privacy policy URL explaining local preferences, optional weather lookup (Open-Meteo coordinates), and optional Health Connect heart-rate reading.
2. **App Content → Health Apps Declaration:** Select **Wellness / Stress Management / Sleep** (not medical diagnosis/treatment).
3. **Health Connect Permission (`READ_HEART_RATE`):** Declare read-only usage for pacing audio tempo during Focus/Relax sessions.
4. **Foreground Service (`mediaPlayback`):** Declare continuous ambient audio playback with user-visible media notification controls.
5. **App Content → Data Safety:** Disclose in-app purchases (RevenueCat / Google Play Billing) and optional location/health reads (never sold or shared for ads).
