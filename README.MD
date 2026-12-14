# Adtelligent Swift SDK for iOS

Binary iOS SDK for integrating Adtelligent In-App Ads into your application. Supports banner and full-screen interstitial placements, VAST/outstream video, and a rich event system — with first-class SwiftUI and UIKit APIs.

---

## Requirements

- iOS 15+
- Xcode 16+
- Swift 5.9+

---

## Installation

### Swift Package Manager — Xcode UI

1. Open your project in Xcode.
2. Go to **File → Add Packages...**
3. Enter the repository URL:

```
https://github.com/Adtelligent/AdtelligentSwiftSDK
```

4. Choose **Up to Next Major Version**.
5. Select the latest available version.
6. Add the package to your app target.

### Swift Package Manager — Package.swift

```swift
dependencies: [
    .package(
        url: "https://github.com/Adtelligent/AdtelligentSwiftSDK",
        from: "0.6.1"
    )
]
```

```swift
.target(
    name: "YourApp",
    dependencies: [
        .product(name: "AdtelligentSwiftSDK", package: "AdtelligentSwiftSDK")
    ]
)
```

### CocoaPods

```ruby
platform :ios, '15.0'
use_frameworks!

target 'YourApp' do
  pod 'AdtelligentSwiftSDK', :podspec => 'https://raw.githubusercontent.com/Adtelligent/AdtelligentSwiftSDK/main/AdtelligentSwiftSDK.podspec'
end
```

Then run `pod install`. The CocoaPods trunk became read-only in December 2026 and stops at 0.6.1, so the pod
points at the podspec in this repository instead; `main` always holds the latest release. To pin a release
after 0.7.0, put its tag in the URL in place of `main`.

---

## SDK Version

`AdtelligentSDK.version` reports the linked SDK's release version at runtime (e.g. `"0.4.0"`) —
useful for logging or support requests:

```swift
import AdtelligentSwiftSDK

print(AdtelligentSDK.version)
```

---

## Logging

Enable the SDK's own console logging at runtime, and read back recent log lines for your own
debug/QA UI:

```swift
AdtelligentSDK.isLoggingEnabled = true

for entry in AdtelligentSDK.recentLogEntries {
    print(entry.date, entry.message)
}
```

`recentLogEntries` is bounded to the most recent 500 lines captured while logging was enabled.

To debug a creative itself, also set `AdtelligentSDK.isJSLoggingEnabled = true` (it has no effect
unless `isLoggingEnabled` is on). The SDK log then also gets the ad's own `console` output, its uncaught
JS errors (`[uncaught]`) and one
`[net]` line per resource the ad loads, with its URL, duration and size. HTTP status is not
included. On iOS 16.4+, ad views created after the flag is set can also be inspected from
Safari's Develop menu, which shows full requests and responses.

---

## Privacy & Permissions

### App Transport Security

Add the following to your `Info.plist` to allow ad network traffic:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

### App Tracking Transparency (ATT)

The SDK reads the IDFA automatically when ATT is authorized. Add a usage description to your `Info.plist`:

```xml
<key>NSUserTrackingUsageDescription</key>
<string>This identifier will be used to deliver personalized ads.</string>
```

Request authorization before loading ads, or pass `DefaultIDFAProvider(requestPermissionsOnLoad: true)` when constructing an `AdRequest` to let the SDK request authorization automatically during the first load.

### Location (optional)

If your app already has location permission, the SDK appends GPS coordinates to ad requests automatically — no extra configuration required. The SDK never requests location permission on its own.

---

## Architecture Overview

```
Configuration          — targeting signals (aid, app info, geo, privacy, video, …)
    └── AdRequest                     — bundles a Configuration for any placement (banner,
                                         interstitial, rewarded, rewarded interstitial); also
                                         carries PlayerOptions for VAST/outstream video responses

AdSize                  — banner size, set once up front (fixed IAB constants, an adaptive
                           factory, or .expandable for banners that auto-resize in place up to a
                           max height as their creative grows); passed to
                           BannerAdController/UIBannerAdView at construction

PlayerOptions           — configures the VAST/outstream video player (audio, close-button delay,
                           countdown, viewability threshold, in-place recovery of a failed ad,
                           etc.) via AdRequest.playerOptions; ignored for plain banner responses

SwiftUI API
    BannerAdController — takes an AdSize; showsCloseButton defaults true, settable afterward;
                          manages request queueing and view lifecycle
    BannerAdView       — SwiftUI view that hosts the ad WebView

UIKit API
    UIBannerAdView     — takes an AdSize; showsCloseButton defaults true, settable afterward;
                          UIView subclass; async/await load

Full-screen (interstitial / rewarded / rewarded interstitial)
    InterstitialAd           — async static factory taking a plain AdRequest; no reward
    RewardedAd               — async static factory taking a plain AdRequest + Reward; grants the
                                reward on completion
    RewardedInterstitialAd   — async static factory taking a plain AdRequest + Reward; meant for
                                natural app transitions (your app supplies its own intro/skip
                                screen)
    FullScreenAdDelegate     — shared presentation-lifecycle callbacks
    RewardedAdDelegate       — FullScreenAdDelegate + didEarnReward, used by the two reward formats
```

---

## Configuration

`Configuration` groups all targeting and context signals for a single placement. Only `aid` is required; every other field is optional and overrides the SDK's auto-detected value.

```swift
let config = Configuration(
    aid: "12345",
    app: AppInfo(appName: "My App", appBundle: "com.example.myapp"),
    privacy: PrivacyInfo(gdpr: 1, gdprConsent: "<base64 TCString>")
)
```

Ad size is **not** part of `Configuration` — it's set separately via `AdSize` (see
[Banner Sizing](#banner-sizing-adsize) below).

The SDK auto-populates:
- `appName`, `appBundle`, `appVersion` — from `Bundle.main`
- `deviceModel`, `deviceOS`, `deviceOSV`, `deviceLang` — from `UIDevice` and `Locale`
- `geoLat`, `geoLon` — from Core Location when permission is granted
- `idfa` — from `ATTrackingManager` when ATT is authorized

Explicitly provided values always take precedence over auto-detected ones.

### Configuration Sub-structs

| Sub-struct | Purpose |
|---|---|
| `RequestInfo` | User-agent, cache-buster, CPM floor, ad duration |
| `AppInfo` | App name, bundle ID, Store URL, domain, version |
| `Identifiers` | IDFA, IDFV, ADID and their hashed variants |
| `GeoInfo` | Lat/lon, country, city, ZIP, DMA |
| `DeviceInfo` | Model, make, OS, language, connection type |
| `AdInfo` | Ad position, media type, slot ID, brand-safety rating |
| `PrivacyInfo` | GDPR, CCPA/USPrivacy, COPPA, ATT status, GPP, schain |
| `VideoInfo` | Mute, autoplay, skip settings, MIME type, playback method |
| `ContentInfo` | Title, series, episode, category, keywords, channel |
| `PodInfo` | Pod duration and slot limits for multi-ad video breaks |

---

## Requests

### AdRequest — Banner / Display

```swift
// Minimal
let request = AdRequest(configuration: Configuration(aid: "12345"))

// With targeting overrides
let request = AdRequest(
    configuration: Configuration(
        aid: "12345",
        privacy: PrivacyInfo(gdpr: 0)
    )
)
```

Pass the request to `BannerAdController.loadAd(request:)` (SwiftUI) or `UIBannerAdView.loadAd(request:)` (UIKit).

If the response is a VAST/outstream video, `playerOptions` configures the player. For example,
to re-request a replacement in place when an ad fails, instead of ending the unit:

```swift
let request = AdRequest(
    configuration: Configuration(aid: "12345"),
    playerOptions: PlayerOptions(adRecovery: .init(maxRecycles: 3, window: 60))
)
```

---

## Banner Sizing (`AdSize`)

Banner size is set once, up front, via `AdSize` — not through `Configuration`. Pass it when
constructing a `BannerAdController` (SwiftUI) or `UIBannerAdView` (UIKit):

```swift
// Fixed IAB sizes
AdSize.standardBanner    // 320×50
AdSize.mediumRectangle   // 300×250
AdSize.leaderboard       // 728×90

// Arbitrary fixed size
AdSize(width: 320, height: 50)

// Adaptive — computed from the available width
AdSize.portraitAnchored(width: 393)
AdSize.landscapeAnchored(width: 852)
AdSize.currentOrientationAnchored(width: 393)          // @MainActor

AdSize.portraitInline(width: 393, maxHeight: 250)
AdSize.landscapeInline(width: 852, maxHeight: 250)
AdSize.currentOrientationInline(width: 393, maxHeight: 250)   // @MainActor
```

### Resizing

Call `updateAdSize(_:)` on either type to resize an existing banner. If an ad is already loaded,
this automatically re-requests it at the new size — no need to build a new `AdRequest` or call
`loadAd(request:)` again yourself:

```swift
controller.updateAdSize(.landscapeAnchored(width: newWidth))   // SwiftUI
bannerView.updateAdSize(.landscapeAnchored(width: newWidth))   // UIKit
```

### AdRequest — Full-screen

Full-screen formats take the same `AdRequest` as banners — just pass it to the format's own
`load(request:...)` factory, which sizes and tags it automatically (screen dimensions come from
the active key window, no size to specify yourself):

```swift
let request = AdRequest(configuration: Configuration(aid: "12345"))
let ad = try await InterstitialAd.load(request: request)   // fully loaded, ready to present
```

There's no separate pre-fetch step — `load(request:...)` itself *is* the full load (network fetch
+ player setup). To preload ahead of the moment you actually want to show an ad, call it early and
hold onto the returned `InterstitialAd`/`RewardedAd`/`RewardedInterstitialAd`; `present(from:)` on
it later is then instant. See [Full-Screen Ads](#full-screen-ads) below for the reward-specific
pieces of `RewardedAd.load(request:reward:)` / `RewardedInterstitialAd.load(request:reward:)`.

---

## Banner Ads

### SwiftUI

Use `BannerAdView` with a `BannerAdController`. The controller handles request queueing: if `loadAd` is called before the SwiftUI view has appeared, the request is stored and dispatched automatically once the view initializes.

```swift
import AdtelligentSwiftSDK
import SwiftUI

struct ContentView: View {
    @State private var controller: BannerAdController? = BannerAdController(adSize: .standardBanner)

    var body: some View {
        VStack {
            if let controller {
                BannerAdView(controller: controller) {
                    // Called when the ad closes — update your state here
                    self.controller = nil
                }
            }
        }
        .onAppear {
            let request = AdRequest(configuration: Configuration(aid: "12345"))
            controller?.loadAd(request: request)
        }
    }
}
```

#### Receiving callbacks (SwiftUI)

Implement `BannerAdViewDelegate` and set it on the controller before loading:

```swift
class MyAdDelegate: BannerAdViewDelegate {
    func bannerAdDidLoad(aid: String) {
        print("Ad loaded for placement \(aid)")
    }

    func bannerAd(aid: String, didFailWithError error: Error) {
        print("Ad failed: \(error.localizedDescription)")
    }

    func bannerAd(aid: String, didReceiveEvent event: Event, userInfo: [String: Any]?) {
        print("Event: \(event.rawValue)")
    }

    func bannerAd(aid: String, didReceivePlayerError message: String) {
        print("Player error: \(message)")
    }
}

let delegate = MyAdDelegate()
controller.delegate = delegate
```

#### Close button

Banners show a built-in close button by default. Set `showsCloseButton = false` after construction
to hide it (e.g. if you render your own dismiss UI) — it's a UI-only change and never requires
reloading the ad, and can be flipped back at any time:

```swift
let controller = BannerAdController(adSize: .standardBanner)
controller.showsCloseButton = false
```

### UIKit

`UIBannerAdView` exposes an `async throws` API. It sizes itself from `adSize` — constrain its
leading edge and one vertical edge only, and do **not** add an external width/height constraint,
then call `loadAd(request:)`.

```swift
import AdtelligentSwiftSDK
import UIKit

class BannerViewController: UIViewController, UIBannerAdViewDelegate {

    private let bannerView = UIBannerAdView(adSize: .standardBanner)

    override func viewDidLoad() {
        super.viewDidLoad()

        bannerView.delegate = self
        bannerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bannerView)

        NSLayoutConstraint.activate([
            bannerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bannerView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
        ])

        Task {
            do {
                let request = AdRequest(configuration: Configuration(aid: "12345"))
                try await bannerView.loadAd(request: request)
            } catch {
                print("Ad failed to load: \(error.localizedDescription)")
            }
        }
    }

    // MARK: UIBannerAdViewDelegate

    func bannerAdViewDidLoad(_ banner: UIBannerAdView) { }

    func bannerAdView(_ banner: UIBannerAdView, didFailToLoadWithError error: Error) { }

    func bannerAdView(_ banner: UIBannerAdView, didReceiveEvent event: Event, userInfo: [String: Any]?) { }

    func bannerAdView(_ banner: UIBannerAdView, didReceivePlayerError message: String) { }
}
```

`showsCloseButton` works the same way as the SwiftUI controller — defaults to `true`, set
`bannerView.showsCloseButton` at any time to change it:

```swift
let bannerView = UIBannerAdView(adSize: .standardBanner)
bannerView.showsCloseButton = false
```

---

## Full-Screen Ads

Three formats share the same load-then-`present(from:)` pattern and delegate protocols. The ad
dismisses itself automatically on `Event.close`. Full-screen ads always show the SDK's close button
in the top-right corner, and it responds across the 50×50 pt area MRAID reserves for it; it cannot
be hidden, so a broken creative can never trap the user.

| Type | Reward? | Presented when |
|---|---|---|
| `InterstitialAd` | No | Natural app transitions (level end, screen change, …) |
| `RewardedAd` | Yes | Only after the user explicitly opts in via your own UI (e.g. "Watch an ad to earn 50 coins?") |
| `RewardedInterstitialAd` | Yes | Natural app transitions — **your app must show its own intro screen with reward messaging and a skip option** before presenting |

### Interstitial

Load the ad in the background and present it at the right moment:

```swift
import AdtelligentSwiftSDK

class MyViewController: UIViewController, FullScreenAdDelegate {

    private var interstitialAd: InterstitialAd?

    func preloadAd() {
        Task {
            do {
                let request = AdRequest(configuration: Configuration(aid: "12345"))
                let ad = try await InterstitialAd.load(request: request)
                ad.delegate = self
                self.interstitialAd = ad
            } catch {
                print("Interstitial failed to load: \(error.localizedDescription)")
            }
        }
    }

    func showAd() {
        interstitialAd?.present(from: self)
    }

    // MARK: FullScreenAdDelegate

    func adDidDismiss(_ ad: any FullScreenAd) {
        interstitialAd = nil
    }

    func ad(_ ad: any FullScreenAd, didFailToPresentWithError error: Error) {
        print("Presentation failed: \(error.localizedDescription)")
    }
}
```

**`present(from:)`** resolves to the topmost presented view controller automatically. Pass `nil`
to use the active key-window root.

`preloadAd()` above already *is* the preload — `InterstitialAd.load(request:)` fully loads the ad
(network fetch + player setup), so holding onto its result and calling `present(from:)` on it
later, whenever you're ready, is all "preloading" means here. There's no separate pre-fetch step.

### Rewarded

Present only after the user explicitly opts in via your own UI:

```swift
import AdtelligentSwiftSDK

class MyViewController: UIViewController, RewardedAdDelegate {

    private var rewardedAd: RewardedAd?

    func preloadAd() {
        Task {
            do {
                let request = AdRequest(configuration: Configuration(aid: "12345"))
                let ad = try await RewardedAd.load(request: request, reward: Reward(type: "coins", amount: 50))
                ad.delegate = self
                self.rewardedAd = ad
            } catch {
                print("Rewarded ad failed to load: \(error.localizedDescription)")
            }
        }
    }

    func showAd() {
        rewardedAd?.present(from: self)
    }

    // MARK: RewardedAdDelegate

    func ad(_ ad: any FullScreenAd, didEarnReward reward: any Rewardable) {
        guard let reward = reward as? Reward else { return }
        grantCurrency(amount: reward.amount)
    }

    func adDidDismiss(_ ad: any FullScreenAd) {
        rewardedAd = nil
    }
}
```

`didEarnReward` fires exactly once, when the video plays to completion — not if the user closes
or skips early, and always before `adDidDismiss` if it fires at all. `Reward` is a ready-made
`{type, amount}` conformer to `Rewardable`; conform your own type instead if you need something
richer.

### Rewarded Interstitial

Same loading/presentation API as `RewardedAd`, but meant to be shown automatically at natural app
transitions rather than after explicit opt-in. **This SDK does not render an intro/consent
screen** — show your own (reward messaging + a skip option) before calling `present(from:)`:

```swift
let request = AdRequest(configuration: Configuration(aid: "12345"))
let ad = try await RewardedInterstitialAd.load(request: request, reward: Reward(type: "coins", amount: 50))
// ... show your own intro screen, then, if the user doesn't skip:
ad.delegate = self   // RewardedAdDelegate
ad.present(from: self)
```

### FullScreenAdDelegate / RewardedAdDelegate

All three formats share `FullScreenAdDelegate`. `RewardedAd`/`RewardedInterstitialAd` use
`RewardedAdDelegate`, which adds `didEarnReward` on top. Every method except
`ad(_:didReceiveEvent:userInfo:)` and `ad(_:didReceivePlayerError:)` has a default no-op
implementation, so implement only what you need. Load success/failure isn't delivered here — it's
already covered by the throwing async factory (`try await X.load(request:)`).

| Method | When |
|---|---|
| `adWillPresent(_:)` | Immediately before the ad is presented |
| `adWillDismiss(_:)` | Immediately before the ad is dismissed |
| `adDidDismiss(_:)` | After dismissal has finished |
| `adDidRecordImpression(_:)` | An impression is recorded |
| `adDidRecordClick(_:)` | The user clicks the ad |
| `ad(_:didFailToPresentWithError:)` | Presentation fails (already presenting, or no suitable view controller available) |
| `ad(_:didReceiveEvent:userInfo:)` | Any lifecycle event fires — `.close` arrives here as dismissal *begins*, before `adDidDismiss(_:)` |
| `ad(_:didReceivePlayerError:)` | The video player hits a runtime error |
| `ad(_:didEarnReward:)` *(RewardedAdDelegate only)* | The reward is earned (video played to completion) |

---

## Events

`Event` is an enum whose `rawValue` matches the event name sent from the ad's JavaScript layer.

### Common events

| Event | Description |
|---|---|
| `.noAds` | Server returned no fill for this placement |
| `.campaignReceived` | A campaign was fetched and is ready to render |
| `.campaignUserClick` | User tapped a campaign click target; URL opened automatically |
| `.swipeSlider` | User swiped to a different slide in a carousel ad |
| `.slideClick` | User tapped a slide in a carousel ad; URL opened automatically |
| `.close` | Ad requested dismissal; the containing view is removed automatically |
| `.adClick` | The creative opened a URL through `mraid.open`; URL opened automatically |

### Video events

| Event | Description |
|---|---|
| `.videoLoaded` | Ad creative loaded and ready to play |
| `.videoStarted` | Playback began |
| `.videoPaused` / `.videoResumed` | Pause/resume |
| `.videoComplete` | Played to the end |
| `.videoSkipped` | User skipped the ad |
| `.videoError` | Player runtime error (`userInfo[Event.UserInfoKey.data]` has the message) |
| `.videoImpression` | Impression recorded |
| `.videoFirstQuartile` / `.videoMidpoint` / `.videoThirdQuartile` | Progress milestones |
| `.videoMute` / `.videoUnmute` | Volume toggle |
| `.videoClickthrough` | User clicked through the ad |
| `.adClick` | User tapped through on the ad; the player has already opened the destination |
| `.adSequenceComplete` | The player's session counters (see UserInfo keys). It can also fire mid-playback, so don't tear anything down on it |

### UserInfo keys

```swift
// aid is always present
let aid = userInfo?[Event.UserInfoKey.aid] as? String

// present for swipeSlider and slideClick
let index = userInfo?[Event.UserInfoKey.index] as? Int

// present for campaignReceived and campaignUserClick
let campaignID = userInfo?[Event.UserInfoKey.campaignID] as? Int64
let sourceID   = userInfo?[Event.UserInfoKey.sourceID]   as? Int64

// present for campaignUserClick and slideClick
let clickURL = userInfo?[Event.UserInfoKey.clickURL] as? String

// present for events that carry a player payload (e.g. videoError)
let data = userInfo?[Event.UserInfoKey.data] as? String

// present for adSequenceComplete
let opportunities = userInfo?[Event.UserInfoKey.opportunityCount] as? Int
let impressions   = userInfo?[Event.UserInfoKey.impressionCount]  as? Int
let errors        = userInfo?[Event.UserInfoKey.errorCount]       as? Int
```

---

## MRAID and Viewability

Every ad the SDK renders in a WebView (banners, and HTML creatives in full-screen formats) runs inside an MRAID 3.0
container. There is nothing to configure.

- **Viewability is measured natively.** JavaScript inside a WebView cannot see where the WebView sits on the app's
  screen, so the SDK measures the visible share of the ad view itself — clipping by scroll views and parent views,
  the screen edges, the app going to the background, and anything the app draws over the ad (views, SwiftUI
  overlays, sheets, alerts) — and pushes every change to the creative as `exposureChange`. A banner below the fold
  counts as not viewable until it is scrolled into view; covered parts come off `exposedPercentage` and are passed
  as `occlusionRectangles`. A view or layer that draws anything covers its whole rectangle, so a semi-transparent
  overlay counts as covering.
- **Clicks.** `mraid.open(url)` opens the URL outside the app and is reported as `.adClick`. A tap that reaches the
  SDK through more than one channel opens the URL once.
- **Close.** `mraid.close()` is reported as `.close`: a banner is removed, a full-screen ad is dismissed. A
  full-screen creative needs no close button of its own (the SDK draws one) and should keep its top-right
  50×50 pt free.
- **Open Measurement.** The SDK includes the IAB Open Measurement SDK (partner `Adtelligent`) and opens an OM
  session for every HTML ad, banners and full-screen alike; the SDK's close button is registered as a friendly
  obstruction. VAST ads are not measured through OM.
- **Placement type** is `inline` for banners and `interstitial` for full-screen formats.
- **Not supported:** `expand`, `resize`, `storePicture` and `createCalendarEvent` fire an MRAID `error` event.
  `supports()` returns `true` for `tel` and `inlineVideo` only.
- **`window.MRAID_ENV`** carries `version`, `sdk` (`"AdtelligentSwiftSDK"`), `sdkVersion` and `appId` (the app's
  bundle identifier).

Limitations:

- Other opaque views covering the ad (sheets, app overlays) are not detected; the ad still counts as visible.
- A cross-origin iframe inside the creative gets no `mraid` object.

---

## Error Handling

All throwing methods surface `AdtelligentError`:

| Case | Meaning |
|---|---|
| `.adtelligentError(String)` | Server returned an error message |
| `.vastError(String)` | VAST response contained a `<ServerError>` element |
| `.invalidResponse` | Unexpected HTTP status or missing body |
| `.invalidData` | Response body could not be parsed |
| `.networkUnavailable` | No network connection |
| `.transportError(String)` | URLSession transport error |
| `.configurationError` | SDK component not wired up correctly |
| `.serializationFailed` | JSON encode/decode failure |
| `.unknownError` | No additional context available |
| `.adAlreadyPresenting` | `present(from:)` called again before the previous presentation was dismissed |
| `.presenterUnavailable` | No suitable view controller currently available to present from |

```swift
do {
    let ad = try await InterstitialAd.load(request: request)
    ad.present(from: nil)
} catch AdtelligentError.vastError(let message) {
    print("VAST error: \(message)")
} catch AdtelligentError.networkUnavailable {
    print("No internet connection")
} catch {
    print("Load failed: \(error.localizedDescription)")
}
```

---

## Advanced: Custom IDFA Provider

Implement `IDFAProvider` to substitute a test double during unit tests or to supply a custom ATT flow:

```swift
class TestIDFAProvider: IDFAProvider {
    var requestPermissionsOnLoad: Bool { false }
    var canRequestTrackingAuthorization: Bool { false }
    var trackingAuthorizationStatus: ATTrackingManager.AuthorizationStatus { .authorized }

    func isTrackingAccessNotDetermined() -> Bool { false }
    func isTrackingAccessAvailable() -> Bool { true }

    func requestTrackingAuthorization(completionHandler: @escaping @Sendable (ATTrackingManager.AuthorizationStatus) -> Void) {
        completionHandler(.authorized)
    }

    @discardableResult
    func requestTrackingAuthorization() async -> ATTrackingManager.AuthorizationStatus { .authorized }

    func idfa() -> String? { "00000000-0000-0000-0000-000000000000" }
}

let request = AdRequest(
    configuration: Configuration(aid: "12345"),
    idfaProvider: TestIDFAProvider()
)
```

---

## License

The files in this repository (`Package.swift`, documentation) are licensed under the
[Apache License 2.0](LICENSE). The AdtelligentSwiftSDK binary framework, including the
`.xcframework` attached to this repository's releases, is not covered by that license. It is
Copyright © 2026 Adtelligent Inc. and is licensed under the
[Adtelligent Mobile SDK License Agreement](SDK-LICENSE), which also ships as `LICENSE` inside
the release zip. The framework includes the IAB Open Measurement SDK, which is licensed under the
[Open Measurement License for Native-App Measurement](OMLICENSE), also shipped as `OMLICENSE`
inside the release zip.
