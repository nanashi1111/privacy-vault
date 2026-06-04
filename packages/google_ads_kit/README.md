# google_ads_kit

A production-ready Flutter package for managing Google AdMob **banner**, **interstitial**, **rewarded video**, **rewarded interstitial**, **native advanced**, and **app open** ads. Designed to be easy to drop into any project.

---

## Features

| Ad type | Class | Notes |
|---|---|---|
| App-wide ad management | `AutoInterstitialManager` + `AutoInterstitialObserver` | Singleton with navigation & app open ad triggers |
| Banner | `BannerAdController` + `BannerAdWidget` | Adaptive, MREC, standard sizes |
| Interstitial (full-screen) | `InterstitialAdController` | Auto-reload, display interval gating |
| Rewarded video | `RewardedAdController` | Returns `AdReward` via callback |
| Rewarded interstitial | `RewardedInterstitialAdController` | Skippable rewarded full-screen |
| Native advanced | `NativeAdController` + `NativeAdWidget` | Shimmer loading, collapsible widget |
| App open | `OpenAppAdController` | Auto-show on resume, 4-hour expiry |

---

## Installation

Add to your project's `pubspec.yaml`:

```yaml
dependencies:
  google_ads_kit:
    path: packages/google_ads_kit   # or use git/pub when published
```

---

## Android setup

In `android/app/src/main/AndroidManifest.xml`, add your AdMob App ID:

```xml
<manifest>
  <application>
    <!-- Replace with your real App ID -->
    <meta-data
      android:name="com.google.android.gms.ads.APPLICATION_ID"
      android:value="ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX"/>
  </application>
</manifest>
```

---

## iOS setup

In `ios/Runner/Info.plist`, add:

```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX</string>
<!-- Required for iOS 14+ -->
<key>SKAdNetworkItems</key>
<array>
  <dict>
    <key>SKAdNetworkIdentifier</key>
    <string>cstr6suwn9.skadnetwork</string>
  </dict>
</array>
```

---

## Quick start

### 1. Initialize in `main.dart`

```dart
import 'package:google_ads_kit/google_ads_kit.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Production:
  await GoogleAds.initialize(AdsConfig(
    bannerAdUnitId:                'ca-app-pub-XXX/banner_id',
    interstitialAdUnitId:          'ca-app-pub-XXX/interstitial_id',
    rewardedAdUnitId:              'ca-app-pub-XXX/rewarded_id',
    rewardedInterstitialAdUnitId:  'ca-app-pub-XXX/rewarded_interstitial_id', // optional
    nativeAdUnitId:                'ca-app-pub-XXX/native_id',               // optional
    openAppAdUnitId:               'ca-app-pub-XXX/open_app_id',             // optional
  ));

  // During development — use Google's official test IDs:
  // await GoogleAds.initialize(AdsConfig.test());

  // Optional: set up app-wide interstitial ads (see section 3).
  AutoInterstitialManager.instance.init(navigatorKey: navigatorKey);

  runApp(const MyApp());
}
```

---

### 2. Banner ad

Display a banner at a fixed position in your layout (e.g. bottom of screen).

```dart
import 'package:google_ads_kit/google_ads_kit.dart';

class MyScreen extends StatefulWidget {
  const MyScreen({super.key});

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  late final BannerAdController _banner;

  @override
  void initState() {
    super.initState();
    _banner = BannerAdController(
      size: BannerSize.adaptiveBanner, // or banner, largeBanner, mediumRectangle
    );
    _banner.load();
  }

  @override
  void dispose() {
    _banner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const Center(child: Text('My content')),
      bottomNavigationBar: BannerAdWidget(
        controller: _banner,
        placeholder: const SizedBox(height: 50),
      ),
    );
  }
}
```

**Available sizes:**

| `BannerSize` | Dimensions | Use case |
|---|---|---|
| `banner` | 320 x 50 | Standard banner |
| `largeBanner` | 320 x 100 | Taller standard banner |
| `mediumRectangle` | 300 x 250 | In-feed / scroll content |
| `adaptiveBanner` | Full-width, adaptive height | Recommended for most placements |

---

### 3. Interstitial ad

Full-screen ads shown at natural transition points. Supports a **display interval** to avoid showing ads too frequently.

#### App-wide usage with `AutoInterstitialManager` (recommended)

The package ships with a built-in `AutoInterstitialManager` singleton and an `AutoInterstitialObserver`. Together they automatically show interstitial ads on every forward navigation (push) and an **app open ad** when the app returns to the foreground from background.

Pass a `GlobalKey<NavigatorState>` so the preload dialog can obtain a valid `BuildContext` when showing ads from outside the widget tree.

```dart
import 'package:google_ads_kit/google_ads_kit.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GoogleAds.initialize(AdsConfig.test());

  // Initialize with a custom interval, or omit for the default (30s).
  // App open ads are enabled by default when returning from background.
  AutoInterstitialManager.instance.init(
    navigatorKey: navigatorKey,
    displayInterval: const Duration(seconds: 45),
    enableOpenAppAd: true, // default: true
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      navigatorObservers: [AutoInterstitialObserver()],
      home: const HomeScreen(),
    );
  }
}
```

Call `activate()` when the user reaches the main screen — ads won't show before this:

```dart
@override
void initState() {
  super.initState();
  AutoInterstitialManager.instance.activate();
}
```

To update the display interval at runtime (e.g. from a remote config):

```dart
AutoInterstitialManager.instance.displayInterval = const Duration(seconds: 60);
```

#### Per-screen usage with `InterstitialAdController`

Use this when you need direct control over when interstitials appear.

```dart
import 'package:google_ads_kit/google_ads_kit.dart';

late final InterstitialAdController _interstitial;

@override
void initState() {
  super.initState();
  _interstitial = InterstitialAdController(
    // Minimum 30 seconds between consecutive ads (default).
    // Set to Duration.zero to disable interval gating.
    displayInterval: const Duration(seconds: 30),
    autoReload: true,
  );
  _interstitial.load();
}

Future<void> _onLevelComplete() async {
  final result = await _interstitial.show(context: context);
  // Result is informational — never block user flow.
  debugPrint('Ad result: $result'); // shown, blocked, notReady, or error
  _goToNextLevel();
}

@override
void dispose() {
  _interstitial.dispose();
  super.dispose();
}
```

**Display interval behavior:**

| Scenario | Result |
|---|---|
| First call to `show()` | Always shows (no previous timestamp) |
| Called again within interval | `InterstitialShowResult.blocked` — no ad shown |
| Called after interval elapsed | Shows the ad, resets the timer |
| Ad not loaded yet | `InterstitialShowResult.notReady` |

> **Note:** The last-shown timestamp is persisted via `SharedPreferences`, so the display interval is respected across app restarts.

---

### 4. Rewarded video ad

Full-screen video ads where the user opts in (e.g. "Watch ad for 100 coins"). The `show()` method awaits until the ad is fully dismissed, then returns whether the user earned the reward.

```dart
import 'package:google_ads_kit/google_ads_kit.dart';

late final RewardedAdController _rewarded;

@override
void initState() {
  super.initState();
  _rewarded = RewardedAdController(
    onRewarded: (reward) {
      debugPrint('Earned ${reward.amount} ${reward.type}');
    },
    autoReload: true,
  );
  _rewarded.load();
}

/// show() auto-reloads on notReady when autoReload is true.
Future<void> _onWatchAdTapped() async {
  final result = await _rewarded.show(context: context);
  switch (result) {
    case RewardedShowResult.rewarded:
      // Reward already granted via onRewarded callback.
      break;
    case RewardedShowResult.dismissed:
      // User closed the ad early — no reward.
      break;
    case RewardedShowResult.notReady:
    case RewardedShowResult.error:
      break;
  }
}

@override
void dispose() {
  _rewarded.dispose();
  super.dispose();
}
```

Use `ListenableBuilder` to reactively enable/disable the button based on `isLoaded`:

```dart
ListenableBuilder(
  listenable: _rewarded,
  builder: (context, _) {
    return ElevatedButton(
      onPressed: _rewarded.isLoaded ? _onWatchAdTapped : null,
      child: Text(_rewarded.isLoaded ? 'Watch Ad for 100 Coins' : 'Loading ad...'),
    );
  },
)
```

---

### 5. Rewarded interstitial ad

Similar to rewarded video but can be shown without requiring an explicit user opt-in. The user can still skip the ad. Useful for granting smaller rewards at natural break points.

```dart
import 'package:google_ads_kit/google_ads_kit.dart';

late final RewardedInterstitialAdController _rewardedInterstitial;

@override
void initState() {
  super.initState();
  _rewardedInterstitial = RewardedInterstitialAdController(
    onRewarded: (reward) {
      debugPrint('Bonus: ${reward.amount} ${reward.type}');
    },
    autoReload: true,
  );
  _rewardedInterstitial.load();
}

Future<void> _showBonusAd() async {
  final shown = await _rewardedInterstitial.show(context: context);
  // shown == true if the ad was displayed, false if not ready.
  _proceedToNextLevel();
}

@override
void dispose() {
  _rewardedInterstitial.dispose();
  super.dispose();
}
```

---

### 6. Native advanced ad

Native ads blend into your app's UI using platform-native views. The `NativeAdWidget` shows a **shimmer loading effect** while the ad loads and can be **collapsed** by the user.

#### Platform setup

Native ads require a platform-side ad factory. Register it in your `MainActivity.kt` (Android) or `AppDelegate.swift` (iOS) before Flutter is ready.

**Android** — create a `NativeAdFactoryImpl` class and register it:

```kotlin
// In MainActivity.configureFlutterEngine():
GoogleMobileAdsPlugin.registerNativeAdFactory(
    flutterEngine, "nativeAdFactory", NativeAdFactoryImpl(layoutInflater)
)

// In cleanUpFlutterEngine():
GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, "nativeAdFactory")
```

You also need a native ad XML layout file at `res/layout/native_ad_layout.xml` — see the [google_mobile_ads native ad guide](https://developers.google.com/admob/flutter/native/full-screen) for details.

#### Usage

```dart
import 'package:google_ads_kit/google_ads_kit.dart';

class MyScreen extends StatefulWidget {
  const MyScreen({super.key});

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  late final NativeAdController _nativeAd;

  @override
  void initState() {
    super.initState();
    _nativeAd = NativeAdController(
      factoryId: 'nativeAdFactory', // must match the registered factory ID
    );
    _nativeAd.load();
  }

  @override
  void dispose() {
    _nativeAd.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const Center(child: Text('My content')),
      bottomNavigationBar: NativeAdWidget(
        controller: _nativeAd,
        height: 320,       // height of the ad container (default: 320)
        collapsible: true,  // user can collapse/expand the ad (default: true)
      ),
    );
  }
}
```

**Widget behavior:**

| State | What is shown |
|---|---|
| Loading | Animated shimmer placeholder mimicking the ad layout |
| Loaded | The native ad view rendered by the platform factory |
| Collapsed | A small "Ad" bar — tap to expand back |

---

### 7. App open ad

Full-screen ads shown when the user brings the app to the foreground. Google recommends not showing ads older than 4 hours — `OpenAppAdController` handles this automatically.

#### Automatic via `AutoInterstitialManager` (recommended)

When `enableOpenAppAd` is `true` (default), the manager loads an app open ad and shows it automatically when the app resumes from background. No extra setup needed beyond the standard `init()` call.

```dart
AutoInterstitialManager.instance.init(
  navigatorKey: navigatorKey,
  enableOpenAppAd: true, // default
);
```

#### Standalone usage with `OpenAppAdController`

Use this when you need direct control over app open ad behavior.

```dart
import 'package:google_ads_kit/google_ads_kit.dart';

late final OpenAppAdController _openApp;

@override
void initState() {
  super.initState();
  _openApp = OpenAppAdController(
    autoShowOnResume: true,  // auto-show when app resumes (default: true)
    autoReload: true,        // reload after dismiss (default: true)
    maxAdAge: const Duration(hours: 4), // don't show stale ads (default: 4h)
  );
  _openApp.load();
}

// Or show manually:
Future<void> _showOpenAppAd() async {
  final result = await _openApp.show();
  debugPrint('App open ad result: $result'); // shown, notReady, or error
}

@override
void dispose() {
  _openApp.dispose();
  super.dispose();
}
```

When `autoShowOnResume` is `true`, the controller registers itself as a `WidgetsBindingObserver` and shows the ad on `AppLifecycleState.resumed`. It automatically skips expired ads and reloads.

---

## Preload dialog

All full-screen ad types accept an optional `context` parameter in `show()`. When provided, a brief animated preload dialog is displayed before the actual ad appears, giving the user a smooth transition.

```dart
await controller.show(context: context);  // with preload dialog
await controller.show();                  // without
```

If `context` is `null` (e.g. the navigator isn't mounted yet), `show()` still works — it just skips the preload dialog. `AutoInterstitialManager` handles this automatically via the `navigatorKey` passed during `init()`.

---

## API reference

### `AdsConfig`

| Constructor | Description |
|---|---|
| `AdsConfig(...)` | Provide your production ad unit IDs (`rewardedInterstitialAdUnitId`, `nativeAdUnitId`, `openAppAdUnitId` are optional) |
| `AdsConfig.test()` | Use Google's test IDs (development only) |

### `GoogleAds`

| Member | Description |
|---|---|
| `GoogleAds.initialize(config)` | Awaitable init — call once in `main()` |
| `GoogleAds.isInitialized` | Whether the SDK is ready |
| `GoogleAds.updateRequestConfiguration(...)` | Update targeting/consent at runtime |

### `AutoInterstitialManager`

| Member | Description |
|---|---|
| `AutoInterstitialManager.instance` | Singleton accessor |
| `init({navigatorKey, displayInterval, enableOpenAppAd})` | Call once after `GoogleAds.initialize` — preloads interstitial and app open ads |
| `activate()` | Enable ad display (call when the main screen is reached) |
| `showInterstitial()` | Show interstitial — silently ignores blocked / notReady / error |
| `showOpenApp()` | Show app open ad — silently ignores if not ready or expired |
| `displayInterval` (setter) | Update the minimum `Duration` between interstitial ads at runtime |
| `dispose()` | Release resources and remove lifecycle observer |

### `AutoInterstitialObserver`

A `NavigatorObserver` that calls `AutoInterstitialManager.instance.showInterstitial()` on every forward push. Back navigation (pop) and the initial route are ignored.

### `BannerAdController`

| Member | Description |
|---|---|
| `BannerAdController({size, onLoaded, onFailedToLoad, onImpression, onClicked})` | Constructor |
| `load({adaptiveWidth})` | Load the banner |
| `isLoaded` | Whether the ad is ready to display |
| `ad` | The underlying `BannerAd` instance |
| `dispose()` | Release resources |

### `BannerAdWidget`

| Parameter | Description |
|---|---|
| `controller` | Required `BannerAdController` |
| `placeholder` | Widget shown while loading (default: zero size) |
| `keepSpaceOnFailure` | Reserve height even on failure |

### `InterstitialAdController`

| Member | Description |
|---|---|
| `InterstitialAdController({displayInterval, autoReload, ...callbacks})` | Constructor |
| `load()` | Pre-load the ad |
| `show({context})` | Show if ready — returns `InterstitialShowResult` |
| `isLoaded` | Readiness flag |
| `displayInterval` | Minimum `Duration` between ads (default: 30s) |
| `autoReload` | Re-queue after dismiss (default: `true`) |
| `dispose()` | Release resources |

**`InterstitialShowResult`:** `shown`, `notReady`, `blocked`, `error`

### `RewardedAdController`

| Member | Description |
|---|---|
| `RewardedAdController({onRewarded, autoReload, ...callbacks})` | Constructor |
| `load()` | Pre-load the ad |
| `show({context})` | Show if ready — returns `RewardedShowResult` |
| `isLoaded` | Readiness flag |
| `onRewarded` | Callback with `AdReward(type, amount)` |
| `autoReload` | Re-queue after dismiss (default: `true`) |
| `dispose()` | Release resources |

**`RewardedShowResult`:** `rewarded`, `dismissed`, `notReady`, `error`

**`AdReward`:** `type` (`String`), `amount` (`num`)

### `RewardedInterstitialAdController`

| Member | Description |
|---|---|
| `RewardedInterstitialAdController({onRewarded, autoReload, ...callbacks})` | Constructor |
| `load()` | Pre-load the ad |
| `show({context})` | Show if ready — returns `bool` (`true` = shown) |
| `isLoaded` | Readiness flag |
| `onRewarded` | Callback with `RewardItem` (raw SDK type) |
| `autoReload` | Re-queue after dismiss (default: `true`) |
| `dispose()` | Release resources |

### `NativeAdController`

| Member | Description |
|---|---|
| `NativeAdController({factoryId, onLoaded, onFailedToLoad, onImpression, onClicked, autoReload})` | Constructor |
| `load()` | Load the native ad |
| `isLoaded` | Whether the ad is ready to display |
| `ad` | The underlying `NativeAd` instance |
| `factoryId` | Platform-side factory ID (default: `'nativeAdFactory'`) |
| `dispose()` | Release resources |

### `NativeAdWidget`

| Parameter | Description |
|---|---|
| `controller` | Required `NativeAdController` |
| `height` | Height of the ad container (default: `320`) |
| `collapsible` | Whether the widget can be collapsed/expanded (default: `true`) |

**Widget states:** shimmer placeholder while loading, native ad view when loaded, small "Ad" bar when collapsed.

### `OpenAppAdController`

| Member | Description |
|---|---|
| `OpenAppAdController({autoShowOnResume, autoReload, maxAdAge, ...callbacks})` | Constructor |
| `load()` | Pre-load the ad |
| `show()` | Show if ready and not expired — returns `OpenAppShowResult` |
| `isLoaded` | Readiness flag (also checks expiry) |
| `autoShowOnResume` | Auto-show on app resume via `WidgetsBindingObserver` (default: `true`) |
| `autoReload` | Re-queue after dismiss (default: `true`) |
| `maxAdAge` | Max age before ad is considered stale (default: 4 hours) |
| `dispose()` | Release resources and remove lifecycle observer |

**`OpenAppShowResult`:** `shown`, `notReady`, `error`

### Common callbacks

All full-screen ad controllers share these optional callbacks:

`onAdLoaded`, `onAdFailedToLoad(LoadAdError)`, `onAdShown`, `onAdDismissed`, `onAdFailedToShow(AdError)`, `onAdClicked`, `onAdImpression`

---

## Dependencies

| Package | Purpose |
|---|---|
| `google_mobile_ads` | Google AdMob SDK |
| `shared_preferences` | Persists interstitial display-interval timestamp across app restarts |

---

## Tips

- Use `AdsConfig.test()` while developing to avoid AdMob policy issues.
- For GDPR/IDFA consent, call `GoogleAds.updateRequestConfiguration(...)` after obtaining user consent before loading any ads.
- Use `ListenableBuilder` with any controller to reactively update UI based on `isLoaded` state.
- All controllers extend `ChangeNotifier` — they notify listeners on load/show state changes.
