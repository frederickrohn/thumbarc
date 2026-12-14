# ThumbArc — Ergonomic Split iPad Keyboard

An ergonomic two-handed split QWERTY keyboard for iPadOS, built **without installing Xcode locally** using GitHub Actions cloud macOS runners.

## Features
- **Split QWERTY pinned to both edges** — no reaching into the middle of the screen, and no tiny one-corner floating keyboard.
- **Adjustable Thumb-Arc Contour & Inward Tilt** — keys gently curve and angle to match the natural sweep of your thumbs.
- **Independent Landscape & Portrait Profiles** — automatically switches geometry when you rotate your iPad.
- **Live Companion Tuning App** — drag sliders (arc curve, tilt angle, thumb reach width, key height, spacing, bottom lift) and type on the exact keyboard immediately.
- **Dual Spacebars with Cursor Scrubbing** — drag left or right across either spacebar to move the text cursor.
- **Hold-to-Repeat Backspace, Double-Tap Caps Lock, Auto-Capitalize, Double-Space Period, and 4 Themes**.
- **100% Offline & Private** — zero network requests, zero analytics.

---

## Building Without Xcode (GitHub Actions)

### Option A: Free Cloud Build + Sideload (No Paid Apple Developer Account Needed)
1. Push this repo to your personal GitHub account.
2. Open the **Actions** tab → **Build Unsigned iPad IPA**.
3. Download the `ThumbArc-unsigned-ipa` artifact (`ThumbArc-unsigned.ipa`).
4. Install it on your iPad with **Sideloadly**, **AltStore**, or **SideStore** using your normal Apple ID.

### Option B: Automatic TestFlight Upload (Requires Paid Apple Developer Account — $99/yr)
1. In Apple Developer Portal, create:
   - App ID for the host app (e.g. `com.yourname.thumbarc`) with **App Groups** enabled
   - App ID for the extension (`com.yourname.thumbarc.extension`) with the same **App Group**
   - An **Apple Distribution** certificate (`.p12`) and two **App Store** provisioning profiles
   - An **App Store Connect API Key** (`.p8`)
2. Add these GitHub repository secrets:
   - `APPLE_TEAM_ID`, `APP_BUNDLE_ID`, `APP_GROUP_ID`
   - `DIST_CERT_P12_BASE64`, `DIST_CERT_PASSWORD`
   - `APP_PROFILE_BASE64`, `APP_PROFILE_NAME`
   - `EXT_PROFILE_BASE64`, `EXT_PROFILE_NAME`
   - `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_API_KEY_P8_BASE64`
3. Run **Actions → Deploy to TestFlight** and install from TestFlight on your iPad.

---

## Enabling ThumbArc on Your iPad
1. Open **Settings → General → Keyboard → Keyboards → Add New Keyboard…** → select **ThumbArc**.
2. Tap **ThumbArc** in the list and turn on **Allow Full Access** (only needed so iPadOS lets the companion app share your ergonomic slider settings with the keyboard extension).
3. In any app, press and hold the **Globe** key and choose **ThumbArc**.
