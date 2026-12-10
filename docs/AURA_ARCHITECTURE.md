# Aura (`Λ U R Λ`) — Cross-Platform Flutter Architecture & Brand Blueprint

> **Tagline:** *Sound for your state.*  
> **Platforms:** iOS & Android (Single Flutter codebase + native real-time audio engine)  
> **Inspired by:** Endel (`id1346247457`) — generative psychoacoustic soundscapes synchronized with circadian & ultradian rhythms.

---

## 1. Brand Identity & Design System (From Concept Sheet)

### Visual Concept
- **Wordmark:** `Λ U R Λ` (wide geometric uppercase display tracking)
- **Subtitle:** `Sound for your state.`
- **Logo Anatomy:**
  - `MIND (FOCUS)` — luminous circular glass ring
  - `SOUND (RHYTHM)` — flowing glowing sine-wave ribbon
  - `AURA (ADAPTIVE STATE)` — fused dark obsidian orb bisected by the glowing wave

### Color Tokens (OLED-First)
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `bgObsidian` | `#000000` | Primary OLED true-black player canvas |
| `bgCosmic` | `#080612` | Onboarding, sheets, and ambient radial backdrop |
| `surfaceGlass` | `#120E24` (65% alpha) | Floating glass cards & bottom sheets |
| `auraLavender` | `#B89CFF` | Primary luminous sine wave & rim highlight |
| `auraGlowWhite` | `#F5F3FF` | Peak wave core & active control states |
| `meshViolet` | `#4C378A` | Dotted particle wave mesh at bottom |
| `textPrimary` | `#F5F3FF` (88% alpha) | Headlines & active labels |
| `textSecondary` | `#C4B5FD` (55% alpha) | Subtitles, circadian status, timer labels |

### Mode-Specific Mood Accents
- **Focus:** Luminous Lavender (`#B89CFF`) + Cool Indigo (`#6E56CF`)
- **Sleep:** Deep Midnight Violet (`#5B3FD9`) + Soft Periwinkle (`#8B7CFF`)
- **Relax:** Misty Amethyst (`#A78BFA`) + Soft Seafoam (`#7DD3FC`)
- **Colored Noise / Study (v1.5+):** Silver-Violet (`#CBD5E1` / `#9F8FEF`)

### Real-Time Visuals in Flutter
Use Flutter's `FragmentProgram` (`shaders/*.frag`) on `CustomPainter` (running on Impeller/Skia at 60/120fps):
1. **`aura_orb.frag`**: Renders the glassy dark sphere, top-left rim glow, and the dynamic sine-wave ribbon whose amplitude, frequency, and glow intensity react smoothly to live audio RMS + breathing LFO (`0.12 Hz – 0.25 Hz`).
2. **`particle_wave.frag`**: Renders the subtle dotted undulating mesh along the lower third of the screen.
3. **Idle Fade-Out**: Non-essential UI controls fade to ~15% opacity after 6 seconds of inactivity so the phone acts as a calm ambient object.

---

## 2. Cross-Platform Audio Engine Architecture (iOS + Android)

### Why Not Pure Dart Audio?
Real-time generative soundscapes require **sample-accurate mixing, zero-glitch crossfades, dynamic low-pass filtering, reverb, and procedural noise/oscillators** without Dart garbage-collection pauses.

### Recommended Stack
| Component | Package / Tech | Role |
| :--- | :--- | :--- |
| **DSP & Mixer Engine** | **`flutter_soloud`** (C++ SoLoud via `dart:ffi`) *(or custom C++ miniaudio/DSP FFI module)* | Real-time C++ audio thread on iOS (`CoreAudio`) & Android (`Oboe`/`OpenSL ES`), multi-bus mixing, biquad filters, reverb, procedural waveforms/noise, live FFT/RMS data for the Aura orb shader. |
| **Background & OS Controls** | **`audio_service`** | Keeps audio alive when screen is locked; renders iOS Control Center / Lock Screen Now Playing & Android Media Notification. |
| **State Management** | **`flutter_riverpod`** | Reactive circadian state, mode switching, timer state, and subscription entitlements. |
| **Haptics** | Flutter `HapticFeedback` + **`vibration`** (for fine-grained Android/iOS tactile curves) | Weighted tactile ticks when scrubbing timers or switching states. |
| **Biometrics & Context** | **`health`** (HealthKit / Health Connect), **`geolocator`**, **`sensors_plus`** | Optional heart-rate pacing, local solar elevation calculation, step cadence for *Move* mode. |
| **Monetization** | **`purchases_flutter`** (RevenueCat) | Unified StoreKit 2 (iOS) & Google Play Billing (Android) subscriptions + Lifetime unlock. |

---

## 3. Generative Sound Engine Design (4-Layer Node Graph)

Every mode (**Focus**, **Sleep**, **Relax**) drives a shared 4-layer local mixer controlled by a `CircadianModulator`:

```text
[Wake/Sleep Schedule + Local Time + Weather + Optional HR]
                          │
                          ▼
              [Circadian & Ultradian Model]
       (computes energyIndex 0..1 & phaseLabel)
                          │
                          ▼
         [Mode Parameter Mapper (Focus/Sleep/Relax)]
   ┌──────────┬───────────────┬──────────────┬──────────────┐
   ▼          ▼               ▼              ▼              ▼
Layer 1:   Layer 2:        Layer 3:       Layer 4:       Master
Drone/Pad  Colored Noise   Pentatonic     Micro-Pulse    FX Bus
(Sub+Warm) (Pink/Brown/    Note Scheduler (BPM-locked    (Biquad LP,
            Delta AM)      (Reverb tail)   in Focus)      Spatial Pan)
```

### Acoustic Rules per Mode
1. **Focus**
   - **BPM:** `95 – 120 BPM` (soft tactile pulse, gently nudged by circadian energy or resting HR).
   - **Harmony:** Brighter pentatonic intervals (e.g., Major Pentatonic / Lydian Pentatonic); LP filter cutoff `2.5 kHz – 6 kHz`.
   - **Noise Mask:** Subtle filtered pink noise at `-24 dB` to mask room chatter.
2. **Sleep**
   - **BPM:** `0 BPM` (beatless) after a 3-minute wind-down intro.
   - **Harmony:** Deep low-octave root drones + sparse minor pentatonic chimes; LP filter cutoff `450 Hz – 900 Hz` (zero harsh transients).
   - **Noise Mask:** Warm brown noise with slow `0.5 – 3 Hz` (delta-band) amplitude modulation.
3. **Relax**
   - **BPM:** `55 – 70 BPM` ultra-soft breathing swell (`4s inhale / 6s exhale` visual + filter sweep).
   - **Harmony:** Warm suspended pentatonic pads with lush reverb (`~45%` wet).
   - **Noise Mask:** Soft rain/air texture blended smoothly underneath.

---

## 4. Proposed Project Structure (`c:\Projects\Aura`)

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── theme/
│   │   ├── aura_colors.dart
│   │   ├── aura_typography.dart
│   │   └── aura_theme.dart
│   ├── circadian/
│   │   ├── circadian_model.dart       # 24h circadian + 110m ultradian math
│   │   └── solar_calculator.dart      # Offline sunrise/sunset & light curve
│   └── utils/
│       └── haptics.dart
├── engine/
│   ├── audio_engine.dart              # Abstract interface + state stream
│   ├── soloud_audio_engine.dart       # Real-time 4-layer mixer + FFT/RMS
│   ├── pentatonic_scheduler.dart      # Dissonance-free generative note engine
│   ├── background_audio_handler.dart  # audio_service lock-screen bridge
│   └── sound_mode_config.dart         # Focus / Sleep / Relax / Noise presets
├── features/
│   ├── onboarding/
│   │   ├── onboarding_flow.dart       # 6-screen flow + permission priming
│   │   └── paywall_screen.dart        # Soft paywall (Monthly / Annual / Lifetime + X)
│   ├── player/
│   │   ├── player_screen.dart         # Main OLED canvas + idle fade-out
│   │   ├── widgets/
│   │   │   ├── aura_orb_canvas.dart   # FragmentShader orb + sine wave
│   │   │   ├── mode_selector.dart
│   │   │   └── session_timer_sheet.dart
│   └── insights/
│       └── state_insights_sheet.dart  # Circadian energy curve & calm minutes
shaders/
├── aura_orb.frag
└── particle_wave.frag
assets/
├── stems/                             # Compact .opus / .aac micro-stems
└── chimes/                            # Pentatonic one-shot harmonic samples
```

---

## 5. Platform Configuration Checklist (iOS & Android)

### iOS (`ios/Runner/Info.plist`)
- `UIBackgroundModes`: `audio` (and `fetch` / `processing` if syncing insights)
- `NSHealthShareUsageDescription`: Heart rate pacing for adaptive focus & relaxation
- `NSMotionUsageDescription`: Step cadence detection for Move mode
- `NSLocationWhenInUseUsageDescription`: Local sunrise/sunset & weather mood tuning
- **Native Extensions (Phase 2):** WidgetKit Home/Lock Screen widgets & ActivityKit Live Activities (Focus/Sleep countdown in Dynamic Island)

### Android (`android/app/src/main/AndroidManifest.xml`)
- Permissions: `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `WAKE_LOCK`, `ACTIVITY_RECOGNITION`
- `AudioService` + `MediaButtonReceiver` declaration for background playback
- **Phase 2:** Android Jetpack Glance widget + Health Connect integration

---

## 6. Phased Delivery Plan

1. **Milestone 1 — Core Brand & Generative Player Prototype**
   - Scaffold Flutter app (`com.aura.sound`), implement `aura_orb.frag` + `particle_wave.frag` matching the `Λ U R Λ` brand sheet.
   - Build `CircadianModel` + `SoLoudAudioEngine` with **Focus**, **Sleep**, and **Relax** modes + background `audio_service` playback.
   - Add Focus Timer & Sleep Fade-Out Timer with weighted haptics.
2. **Milestone 2 — Onboarding, Soft Paywall & Noise Suite**
   - 6-step personalized onboarding + contextual permission priming + RevenueCat paywall.
   - Add Colored Noise (White/Pink/Brown) & Nature Elements layer sliders.
3. **Milestone 3 — Biometrics, Weather & OS Surfaces**
   - HealthKit / Health Connect HR sync, local weather brightness adaptation, iOS Live Activities & Android/iOS Widgets.
