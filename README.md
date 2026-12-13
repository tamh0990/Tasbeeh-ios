# مسبحة – Native iOS reconstruction

A native **Swift + SwiftUI** rebuild of the Replit "Tasbeeh" app. It has the same screens, Arabic text, RTL layout, colours, fonts and icons as the original, with no web view, server, Node, CocoaPods or Capacitor.

> **Build status:** this project was prepared and checked on Linux, where iOS apps cannot be compiled.
> It has **not yet been compiled by Xcode**. The first real compile is the `ios-verify` Codemagic workflow
> (or ⌘B in Xcode). See [What was verified](#9-what-was-verified-and-what-was-not).

---

## 1. Problems found in the original project

**Why the app could not work on a phone, even with a successful build**

1. **It is a website, not an app.** The project is Replit's Express + PostgreSQL web template (`server/`, `drizzle.config.ts`, `.replit`) with a React client wrapped in Capacitor.
2. **Every screen depends on a server that doesn't exist on the phone.** The adhkar list, dhikr picker, reset, add/delete and statistics all call `fetch('/api/adhkar')` and `fetch('/api/sessions')`. Inside the iOS app those requests have no server to reach, so all data fails to load.
3. **Fonts load from Google's servers** (`fonts.googleapis.com`), so Tajawal and Amiri disappear offline.
4. **Vibration never worked.** `navigator.vibrate` is not supported in iOS Safari or WKWebView.

**Build and configuration faults**

5. **Mismatched Capacitor versions:** `@capacitor/cli` is `^7.6.0` while `@capacitor/core` and `@capacitor/ios` are `^8.2.0`.
6. **Mismatched app ID:** `capacitor.config.ts` uses `com.harbi.tasbeeh`, while Xcode and Codemagic use `com.harbi.tasbeehapp`.
7. **Invalid device capability:** `Info.plist` has `UIRequiredDeviceCapabilities = armv7`, a 32-bit architecture that current iOS builds don't produce.
8. **Placeholder artwork:** the app icon and splash screen are Capacitor's default placeholders, not the app's own.
9. **Codemagic signing was never set up.** The YAML had no `ios_signing` configuration, so `use-profiles` had no profiles to apply, and it also mixed `npm ci`, a web build, `cap sync`, `pod install --repo-update` and a hand-edited `project.pbxproj` (with mis-indented `DEVELOPMENT_TEAM` lines).
10. **Replit-only and unused material:** Replit Vite plugins, ~45 unused shadcn components, passport, express-session, drizzle and pg are all bundled but unused in the app.

**Bugs in the app itself** (confirmed by rendering the original; see `docs/original-screens/`)

11. **Counts were lost:** choosing another dhikr reset the counter to 0 and discarded the count. `historicalCount` was never increased, so "إجمالي التسبيحات" and "الأكثر تكراراً" always stayed at 0.
12. **Dark mode:** the number on the tap button was almost invisible (near-black `--primary-foreground` on dark green).
13. **Switches broken in RTL:** the knob rendered outside its track (`settings_16_light.jpg`).
14. **Dialogs and toasts rendered left-to-right:** they are portalled outside the `dir="rtl"` container (the `rtl` class used on them isn't a real Tailwind class). For example, the toast showed "!ما شاء الله".
15. **Stats screen side effect:** visiting it sorted the shared adhkar array in place (`adhkar?.sort(...)`), which changed the list order on other screens.

## 2. Technology decision: Swift + SwiftUI (iOS 16+)

| Option | Verdict |
|---|---|
| **Swift + SwiftUI** | ✅ **Chosen.** Native, no third-party dependencies, real haptics, offline storage, one Xcode project that any Apple build environment can compile. It is also what your original specification to Replit asked for. |
| Swift + UIKit | Native too, but about three times more code for this UI, with no benefit. |
| Keep React + Capacitor | It would need a local storage rewrite, a haptics plugin, bundled fonts and fixed versions, and you'd keep the Node → Capacitor → CocoaPods → Xcode chain that produced the build failures. A thin web wrapper also risks App Store rejection under guideline 4.2. |
| Flutter / React Native | A whole new toolchain and dependency tree for a four-screen app, with no advantage over native. |

**How the original look is kept:**
- **Colours:** every colour token from `index.css` is converted exactly (light and dark).
- **Fonts:** the same Tajawal and Amiri font files are bundled in the app.
- **Icons:** the same Lucide icons (v0.453.0, the version the app used) are bundled as vector PDFs.
- **Measurements:** sizes, paddings and corner radii are taken from the Tailwind classes. For example, the tap button is `w-64` (256pt), cards are `rounded-3xl` (24pt) and the dhikr text uses Amiri at 24pt.

**Minimum version:** iOS 16 is the minimum, which covers practically every iPhone in use. The project needs **Xcode 16 or newer** because it uses the Xcode 16 project format.

## 3. Summary of major changes

- **No more server:** the Express/PostgreSQL API is replaced by on-device storage. `TasbeehState` is saved as a small JSON file in Application Support, with atomic writes off the main thread. If the file is ever corrupted it is moved aside, never deleted, and the app starts fresh.
- **Real haptics:** `navigator.vibrate` is replaced by `UIImpactFeedbackGenerator` for each tap and `UINotificationFeedbackGenerator` for milestones.
- **Fixes to behaviour** (everything else is kept exactly as it was):
  - Choosing another dhikr now saves the count in progress as a session and adds it to that dhikr's total, instead of throwing it away.
  - The statistics total, "الأكثر تكراراً" and today's bar include the counter in progress, consistent with "المجموع الكلي" on the home screen.
  - The tap-button number uses the light foreground colour in dark mode (light mode is unchanged).
  - Dialogs and toasts render right-to-left. Their physical layout is kept: the close X is top-right and "نعم" is on the right of "إلغاء".
  - The settings switches are native iOS switches, mirrored correctly for RTL and tinted in the app's green.
  - The dark-mode switch shows the theme actually on screen. The original showed "off" while following a dark system theme.
  - The dhikr picker scrolls if you add many custom adhkar (the original ran off-screen).
- **App icon:** the original's icon was Capacitor's placeholder, so the new icon is built from the app's own logo tile in Settings (green-to-gold gradient with "م" in Amiri). Replace `Tasbeeh/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` if you have your own artwork.
- **Launch screen:** a plain screen in the app's background colour, light or dark. The Capacitor storyboard and splash images are removed.
- **iPhone only** (`TARGETED_DEVICE_FAMILY = 1`). The original targeted iPad too by default, which would require iPad screenshots and iPad review. iPads can still run the app in iPhone mode.
- **Accessibility:** VoiceOver labels on the counter, tabs, cards and switches; Dynamic Type for text, while the counter digits stay fixed-size so the layout never breaks.
- **Unit tests:** 15 tests for every data rule (seed data, taps and milestones, reset, switching dhikr, add and delete, top-3, the 7-day chart, Arabic numerals, saving and loading).

### Feature parity checklist

| Original feature | Native |
|---|---|
| Bottom navigation: العداد · الأذكار · الإحصائيات · الإعدادات (same order, active dot, icon scale) | ✅ |
| Page transition (fade + 10pt slide, 0.2s) | ✅ |
| Big round tap button, Arabic-Indic digits, "اضغط للتسبيح", press animation | ✅ |
| "تغيير الذكر" pill → "اختر الذكر" dialog, active item highlighted | ✅ |
| "المجموع الكلي" + "تصفير" → confirmation "هل تريد تصفير العداد والمجموع الكلي؟" (نعم / إلغاء) | ✅ |
| Milestones 33/66/99/100: gold flash, "ما شاء الله!" toast "أكملت N تسبيحة", haptic | ✅ |
| Six default adhkar, same order | ✅ |
| Adhkar cards with repetition + virtue text, active check badge, "المجموع" | ✅ |
| "إضافة ذكر مخصص" dialog (save disabled when empty), delete custom (not the active one) | ✅ |
| Reference note "حديث حسن – صحيح الترغيب والترهيب" | ✅ |
| Stats: total card with Award watermark, 7-day bar chart (today in gold, tap for tooltip), top 3 | ✅ |
| Settings: vibration, milestone alerts, dark mode, app info "مسبحة – عداد الأذكار", version | ✅ |
| Light / dark / follow-system theme, saved | ✅ |
| All toasts: تم تغيير الذكر · تم تصفير العداد والمجموع · تمت الإضافة بنجاح · تم الحذف بنجاح · لا يمكن حذف الذكر النشط | ✅ |

## 4. Project structure

```
Tasbeeh.xcodeproj/          Xcode project (folder-synchronised groups) + shared scheme "Tasbeeh"
Config/Info.plist           App Info.plist (Arabic, fonts, launch screen, portrait, arm64)
Config/ExportOptions.plist  For manual IPA export
Tasbeeh/
  App/TasbeehApp.swift      Entry point, RTL + Arabic locale, theme
  Models/                   Dhikr/Session/Preferences, all data rules (TasbeehState), JSON file storage
  Store/TasbeehStore.swift  ObservableObject used by the UI
  Theme/Theme.swift         Colour tokens, fonts, Lucide icon view
  Views/                    RootView (header + bottom nav), Home, DhikrList, Stats, Settings, Components
  Resources/                Assets.xcassets (AppIcon, Lucide icons, colours), Fonts/, PrivacyInfo.xcprivacy
TasbeehTests/               Unit tests
codemagic.yaml              CI: ios-verify (unsigned build + tests), ios-app-store (TestFlight)
docs/original-screens/      Screenshots of the ORIGINAL app, for side-by-side comparison
Licenses/                   OFL (Tajawal, Amiri), ISC (Lucide)
```

The original project is not modified. Keep it on its current branch and put this folder on a new branch such as `ios-native`:

```bash
git checkout -b ios-native
git rm -r -q .            # removes the web project from THIS branch only; main is untouched
# copy the contents of this folder into the repo root, then:
git add . && git commit -m "Native SwiftUI reconstruction"
git push -u origin ios-native
```

## 5. Build and run in Xcode (on a Mac)

1. Open `Tasbeeh.xcodeproj` in **Xcode 16 or newer**.
2. Select the **Tasbeeh** scheme and an iPhone simulator, then press **⌘R**.
3. **⌘U** runs the unit tests.
4. To run on your own iPhone, go to the Tasbeeh target → Signing & Capabilities. Team `YTHCWB78HY` and bundle ID `com.harbi.tasbeehapp` are already set, with automatic signing.

Command line equivalent:

```bash
xcodebuild test  -project Tasbeeh.xcodeproj -scheme Tasbeeh -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
xcodebuild build -project Tasbeeh.xcodeproj -scheme Tasbeeh -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
```

## 6. Codemagic setup (no Mac needed)

1. In Codemagic, point the app at the branch containing this project. `codemagic.yaml` must be at the repo root.
2. **Run `ios-verify` first.** It needs no Apple account. It compiles Debug and Release and runs the tests on an iPhone simulator. It also runs automatically on every push.
3. For App Store builds (`ios-app-store`), do this once:
   - **Teams → Integrations → Developer Portal:** keep or recreate the App Store Connect API key integration named **`tesbeen-new`** (this name is referenced in the YAML).
   - **Apple Developer → Identifiers:** make sure the App ID `com.harbi.tasbeehapp` exists.
   - **App Store Connect → Apps → +:** create the app record with this bundle ID (name e.g. "مسبحة – عداد الأذكار", primary language Arabic).
   - **Codemagic → Team settings → codemagic.yaml settings → Code signing identities:**
     - *iOS certificates:* generate (or upload) an **Apple Distribution** certificate.
     - *iOS provisioning profiles:* fetch the **App Store** profile for `com.harbi.tasbeehapp`.
4. Start `ios-app-store`. It installs the profile, archives with build number = Codemagic `$BUILD_NUMBER`, exports the IPA (kept as an artifact) and uploads it to TestFlight.

## 7. Generating an IPA file

- **Codemagic:** `ios-app-store` produces `build/ios/ipa/Tasbeeh.ipa` as a downloadable artifact.
- **Xcode:** select *Any iOS Device (arm64)* → **Product → Archive** → Organizer → **Distribute App** → *App Store Connect* → *Export* (or *Upload*).
- **Terminal:**

  ```bash
  xcodebuild archive -project Tasbeeh.xcodeproj -scheme Tasbeeh -configuration Release \
    -destination 'generic/platform=iOS' -archivePath build/Tasbeeh.xcarchive -allowProvisioningUpdates
  xcodebuild -exportArchive -archivePath build/Tasbeeh.xcarchive \
    -exportOptionsPlist Config/ExportOptions.plist -exportPath build/ipa -allowProvisioningUpdates
  ```

## 8. Preparing for App Store submission

- **Version and build:** set `MARKETING_VERSION` (1.0.0) in build settings for each release; every upload needs a higher build number (handled automatically on Codemagic).
- **Encryption:** `ITSAppUsesNonExemptEncryption = NO` is already in Info.plist, so there's no export-compliance question.
- **Privacy:** `PrivacyInfo.xcprivacy` is included: no tracking, no data collected. In App Store Connect → App Privacy, answer **"Data Not Collected"**. You still need a **Privacy Policy URL**; a one-page statement that the app stores everything on the device and collects nothing is enough.
- **Screenshots:** iPhone 6.9" (1320×2868, e.g. iPhone 16 Pro Max simulator) is required. Take them in the simulator with ⌘S. iPad screenshots aren't needed because the app is iPhone-only.
- **Metadata (Arabic):** name, subtitle (e.g. "عداد الأذكار والتسبيح"), description, keywords (تسبيح، مسبحة، أذكار، ذكر), support URL, category *Lifestyle* (or *Reference*), age rating questionnaire (all "None" → 4+).
- **Review notes:** "Offline tasbeeh counter. No account or login required."
- After TestFlight testing, select the build in the version page and **Submit for Review**.

## 9. What was verified and what was not

| Check | Status |
|---|---|
| Original app analysed file by file; every screen rendered in headless Chrome (mock API, light/dark, iPhone SE / 16 / Pro Max) as a visual reference | ✅ done (`docs/original-screens/`) |
| Every Swift file parsed with the tree-sitter Swift grammar (syntax) | ✅ 13/13 files, 0 errors |
| `project.pbxproj` parsed by an independent pbxproj parser (2 targets found) | ✅ |
| Info.plist, PrivacyInfo, ExportOptions, scheme XML, all asset-catalog JSON | ✅ valid |
| Every font listed in `UIAppFonts` exists; every icon name used in code exists in the asset catalog | ✅ |
| Codemagic YAML parses; `build-ipa` / `use-profiles` flags checked against Codemagic's own CLI | ✅ |
| **Swift type-checking / Xcode compile** | ⏳ **not possible on Linux.** Run `ios-verify` or ⌘B |
| Unit tests executed | ⏳ run by `ios-verify` / ⌘U |
| Visual check on simulator vs `docs/original-screens/` | ⏳ needs a simulator |
| Codemagic signing step (`use-profiles`) editing this Xcode 16-format project | ⏳ confirmed on the first `ios-app-store` run |

If the first Xcode compile reports any error, send me the log. Fixes will be small and local, since the project has no third-party dependencies.
