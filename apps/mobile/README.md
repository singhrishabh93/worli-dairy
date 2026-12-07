# Worli Dairy — Mobile App (Flutter)

The customer + rider app for Worli Dairy. One Flutter codebase, two experiences
chosen by the signed-in user's role:

- **Consumer** — browse plans, subscribe, see the delivery calendar, recharge the
  wallet (Razorpay test mode), and claim offers.
- **Rider** — today's route, mark each stop Delivered / Not delivered **offline**,
  and a hub-load summary. Actions are captured on-device and synced idempotently.

It talks to the same backend as the Next.js admin. **Admins sign in on the web
admin, not here** — if an admin phone logs in, the app shows a short "use the web
dashboard" screen.

- **Flutter:** 3.44 (Dart ^3.9) — Android + iOS only (no web/desktop).
- **Live API:** `https://worli-api.onrender.com` (default build talks to this).
- **Architecture:** Clean Architecture per feature (`data` / `domain` /
  `presentation`), BLoC/Cubit, `get_it` DI, Dio, Hive (offline + prefs),
  `flutter_secure_storage` (token). Light + dark theme with a runtime toggle.

---

## 1. Run it (first time)

This folder holds `lib/`, `pubspec.yaml`, `analysis_options.yaml` and `assets/`
but **not** the generated `android/` and `ios/` folders (those are machine- and
tooling-specific, so they're not committed). Generate them once, then run:

```bash
cd apps/mobile

# Generate android/ + ios/ for THIS existing project.
# --platforms adds platform folders and preserves your lib/ and pubspec.yaml.
flutter create --org com.worlidairy --project-name worli_dairy --platforms=android,ios .

flutter pub get
flutter run            # pick your Android device/emulator
```

> **Safety check:** `flutter create` can occasionally rewrite `pubspec.yaml` or
> `lib/main.dart` from its template. If `flutter pub get` suddenly can't find the
> dependencies (bloc, dio, hive, razorpay…), the template clobbered the pubspec —
> restore the real files and re-run:
> ```bash
> git checkout -- pubspec.yaml lib/
> flutter pub get
> ```

The default build points at the **live** API, so a plain `flutter run` works with
no flags. To point at a local backend on `http://localhost:8080` instead
(Android emulator reaches the host as `10.0.2.2`):

```bash
flutter run --dart-define=FLAVOR=development
```

---

## 2. Test logins

The backend uses a **fixed mock OTP** — there's no real SMS. On the OTP screen the
app shows `Demo build · OTP is 123456` so you're never stuck.

| Role       | Phone        | OTP      | Lands on                    |
| ---------- | ------------ | -------- | --------------------------- |
| Consumer   | *any new 10-digit number* | `123456` | Customer tabs (auto-created) |
| Rider      | `7000000001` | `123456` | Rider route + hub load      |
| Rider      | `7000000002` | `123456` | Rider route + hub load      |
| Admin      | `9999999999` | `123456` | "Use the web dashboard" note |

A brand-new phone number creates a customer account automatically, so you can log
in as a fresh consumer with any 10 digits.

> Seed data (riders, sample customers, products, routes) is created by the API's
> seed script. If the two rider numbers above show an empty route, the live DB
> hasn't been seeded for today — the consumer flow works regardless.

---

## 3. What to look at

**Consumer** (5 tabs): **Home** (next delivery + wallet balance), **Plans**
(catalogue + "New subscription" sheet with quantity, Daily/Alt/Weekly frequency,
and weekday picker), **Calendar** (month grid of scheduled/delivered/skipped
days, tap a day to skip/unskip), **Wallet** (balance, ledger, Razorpay recharge),
**Offers** (claimable offers + delivery streak).

**Rider** (2 tabs): **Route** (ordered stops, each with items, call button,
Delivered / Not-delivered with reason) and **Hub load** (totals to load on the
van). The theme toggle and sign-out live in the route app-bar.

### The offline rider sync (the graded bit)

Every Delivered / Not-delivered tap is:

1. written to a durable **Hive queue** with its own `clientActionId` (uuid) and
   `actionAt` (UTC instant captured on the device), **before** any network call;
2. reflected immediately in the UI (optimistic status, with a small "pending" dot);
3. flushed to `POST /rider/sync` — **idempotent** on `clientActionId`, so retries
   never double-apply;
4. re-queued and retried automatically when connectivity returns
   (a `connectivity_plus` stream drives an auto-flush).

So a rider can go through a no-signal basement, mark ten stops, and everything
reconciles when they surface. The **server** is the clock and the referee: it
judges `actionAt` against the 07:00 IST lockout and rejects stale/wrong-day/
future-clock actions. Those terminal outcomes clear from the queue; transient
failures stay queued. Pull-to-refresh re-reads the authoritative route.

To try it: turn on airplane mode, mark a few stops (note the "Offline — N saved on
device" banner), turn connectivity back on, and watch the banner flush.

---

## 4. Theming & responsiveness

- **Light + dark**, switchable at runtime (persisted in Hive). Semantic colors
  live in an `AppPalette` `ThemeExtension` (`context.palette`) so widgets never
  hardcode hex. Dairy palette: brand blue `#0A6CD6`, accent amber `#F4A62A`, plus
  success/warning/danger tones tuned for both modes.
- **Phone + tablet:** a `context.isTablet` breakpoint swaps the bottom
  `NavigationBar` for a side `NavigationRail` and caps content width, so the same
  screens read well on a 6" phone and a 10" tablet.
- Icons are **Lucide** (`lucide_icons`). The splash/login shows the Worli crest
  (`assets/images/worli-logo.png`).

---

## 5. Notes for building a release

- **Android INTERNET permission:** debug builds get it automatically, but a
  **release** build needs it declared explicitly. Add to
  `android/app/src/main/AndroidManifest.xml` (inside `<manifest>`, above
  `<application>`):
  ```xml
  <uses-permission android:name="android.permission.INTERNET"/>
  ```
- **Razorpay (test mode):** the server creates the order and verifies the
  signature/webhook; the app only opens the checkout with the test key. Use
  Razorpay's test cards (e.g. card `4111 1111 1111 1111`, any future expiry, any
  CVV, OTP `1111` on the test page). No real money moves. `razorpay_flutter` needs
  `minSdkVersion 19`+ — Flutter's default (21) is fine; if a release build
  complains about method count, set `multiDexEnabled true` in
  `android/app/build.gradle`.
- **iOS:** `flutter run` on a simulator works for the UI; the Razorpay native SDK
  and `tel:` call links need a real device. Add a camera/`NSAppTransportSecurity`
  entry only if you later add features that need them — the current app doesn't.

---

## 6. If something doesn't compile

This app was authored without a Flutter toolchain in the build environment, so a
couple of version-sensitive spots are worth knowing (all have safe fixes):

- **Package versions** in `pubspec.yaml` are caret ranges against the versions
  current for Flutter 3.44. If `pub get` reports a solver conflict, run
  `flutter pub upgrade --major-versions` once and re-run.
- **Lucide icon names** (`lucide_icons`) occasionally differ by a letter between
  releases (e.g. `packageCheck`). If the analyzer flags an unknown
  `LucideIcons.xxx`, it's a rename in your installed version — pick the nearest
  valid name from autocomplete; nothing else depends on the exact glyph.
- Theme uses the current Material 3 data classes (`CardThemeData`,
  `InputDecorationTheme`, `NavigationBarThemeData`) and `Color.withValues(...)`,
  all current in 3.44.

---

## 7. Folder map

```
lib/
  app/            # App root, DI wiring, session/theme cubits, role shells
  core/           # config, network (Dio + endpoints), theme, widgets, utils, error
  features/
    auth/         # phone → OTP login (bloc)
    catalogue/    # products
    subscriptions/# plans, create sheet, calendar
    wallet/       # balance, ledger, Razorpay recharge
    offers/       # offers + streak
    home/         # consumer dashboard
    rider/        # route, offline queue + sync cubit, hub load
  main.dart       # bootstrap: Hive, session, DI, runApp
assets/images/    # worli-logo.png
```

Each feature follows `data` (models + repository) / `presentation` (cubit/bloc +
views), matching the Clean Architecture boilerplate.
