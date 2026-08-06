# InAppUpdate

A reusable iOS Swift package that checks the App Store for a newer version of your app and presents Apple’s StoreKit update UI (`SKOverlay` or `SKStoreProductViewController`).

This package focuses on packaging and reuse of an existing update-check workflow. It does not download or install updates itself; iOS and the App Store own that process.

## Requirements

- iOS 14.0+
- Swift 5.9+ / Xcode 15+
- A UIKit host app with an active `UIWindowScene` when presenting StoreKit UI

## Installation

Add the package with Swift Package Manager and select the `InAppUpdate` product.

```swift
dependencies: [
    .package(url: "https://github.com/<org>/InAppUpdate.git", from: "0.1.0")
]
```

Then add the product to your app target:

```swift
.product(name: "InAppUpdate", package: "InAppUpdate")
```

## Quick start

```swift
import InAppUpdate

AppUpdateManager.shared.configureWith(
    service: AppStoreService(appStoreID: "YOUR_APP_STORE_ID"),
    presenter: StoreKitPresenter(),
    config: DefaultAppUpdateConfig()
)

AppUpdateManager.shared.checkForUpdate()
```

Call `configureWith(...)` once during app launch, then call `checkForUpdate()` when your app is ready (for example after splash completion or when a scene becomes active). The package does not observe lifecycle events automatically.

`AppUpdateManager`, `UpdatePresenter`, and the default StoreKit presenter are `@MainActor`. Invoke `configureWith(...)`, `checkForUpdate()`, and custom presenter work from UI / main-actor code.

## App Store ID

`AppStoreService` looks up your app with Apple’s iTunes Lookup API:

```text
https://itunes.apple.com/lookup?id=<APP_STORE_ID>
```

Pass the **numeric App Store track ID**, not the bundle identifier:

```swift
AppStoreService(appStoreID: "YOUR_APP_STORE_ID")
```

`InAppUpdate` does not bundle an App Store ID. Each consuming application must pass its own numeric App Store track ID when creating `AppStoreService`.

## Presentation styles

| Style | StoreKit UI | When |
| --- | --- | --- |
| `.smallView` | `SKOverlay` bottom banner | Default when `useOverlay == true` |
| `.fullView` | `SKStoreProductViewController` in a page sheet | Default when `useOverlay == false` |

Override the presentation style after configuration if needed:

```swift
AppUpdateManager.shared.setInAppUpdateView(.fullView)
```

## Configuration

```swift
DefaultAppUpdateConfig(
    checkInterval: 3 * 24 * 60 * 60, // seconds
    useOverlay: true
)
```

You can also implement `UpdateConfig`, `UpdateService`, or `UpdatePresenter` for custom timing, backends, or UI.

## Snooze semantics

`checkInterval` is a **dismissal cooldown**, not a general network polling interval.

- When the user dismisses the StoreKit update UI, the package stores a snooze timestamp.
- Later `checkForUpdate()` calls are skipped until that interval has elapsed.
- When the installed version is already up to date, the snooze cache is cleared.
- Failed network requests and failed presentations do not write a snooze timestamp.
- Concurrent checks while a request or presentation is already in progress are ignored.

So the current rule is:

> After the user dismisses an available update, do not show it again until `checkInterval` has passed.

It is not:

> Check the App Store only once every `checkInterval`.

## Customization

```swift
final class CustomService: UpdateService {
    func checkVersion(completion: @escaping (Result<AppVersionInfo, Error>) -> Void) {
        // Provide your own version source.
        // Completions may arrive on any queue; the manager hops back to the main actor.
    }
}
```

Custom presenters use a terminal completion callback:

```swift
@MainActor
final class CustomPresenter: UpdatePresenter {
    func showUpdate(
        for appId: String,
        in style: AppUpdateViewType,
        completion: @escaping @MainActor (UpdatePresentationOutcome) -> Void
    ) {
        // Present your UI, then call completion exactly once:
        // - .dismissed when the user closes the UI (manager writes snooze)
        // - .failed when presentation cannot start or load (no snooze; later checks may retry)
        completion(.dismissed)
    }
}
```

Call `completion` **exactly once**. The manager owns snooze and presentation-state transitions from that outcome; custom presenters should not call into `AppUpdateManager` internals.

## Pre-release migration

The public `UpdatePresenter` API evolved before the first release:

- Remove any `dismiss()` implementation on custom presenters.
- Implement `showUpdate(for:in:completion:)` and invoke the supplied completion with `.dismissed` or `.failed`.
- Treat manager and presenter APIs as `@MainActor`.

## Known limitations

- Presentation requires a foreground-active `UIWindowScene`. The package prefers the foreground-active scene that currently owns the key window.
- StoreKit UI behavior can differ between Simulator and device, and depends on App Store availability.
- Logging uses `OSLog` internally and is not currently configurable by consumers.
- This package is iOS-only because it imports UIKit and StoreKit.

### Manual StoreKit validation

Unit tests do not drive Apple StoreKit UI. In an integration host with an active UIKit scene, verify:

1. `.smallView` shows in the foreground key-window scene.
2. Dismissing the overlay snoozes and blocks an immediate second check.
3. Overlay load failure or an unavailable scene allows a later check to retry.
4. `.fullView` presents only after product loading succeeds.
5. Dismissing the full view releases the temporary window and stores snooze.
6. With two connected scenes, presentation targets the foreground scene containing the key window.

## Development

Open the package in Xcode, or build and test from the command line:

```bash
xcodebuild \
  -scheme InAppUpdate \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test
```

Unit tests cover mapper parsing, lookup URL construction, manager lifecycle/version/snooze decisions, and deterministic `URLSession` transport stubs. StoreKit presentation is intentionally not automated.
