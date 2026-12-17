# Changelog

## 0.3.3

- Pin iOS `AppActorPlugin 0.4.4` to keep the `evaluate` revision in sync and align `trackExposure` failure handling with Android.
- Pin Android `com.appactor:appactor-plugin:4.0.4` to await holdout experiment evaluation, preserve exposures when the same user logs in again, and use passive entitlement lookup.

## 0.3.2

- Added `AppActor.instance.trackExposure(experimentKey)` for manual explicit experiment exposure reporting and optional `exposureToken` on `AppActorExperimentAssignment`.
- Pin iOS `AppActorPlugin 0.4.3` and Android `com.appactor:appactor-plugin:4.0.3` (holdout offering suppression, deterministic override order, passive `cachedOfferings`, `X-AppActor-Experiment-Sticky-Action` handling, signed `exposureToken` proofs, and 7-day offline experiment TTL).

## 0.3.1

- Added Wave 8C parity models (`OwnershipType.promotional`, `grace` status alias, entitlement `productType`) and contract tests.
- Pin iOS `AppActorPlugin 0.4.2` and Android `com.appactor:appactor-plugin:4.0.2` (CDN `catalog-v1`, cold-launch disk SWR, negative experiment TTL + 24h revision lock, dynamic customer polling TTL, and persistent exposure retry queue).

## 0.3.0

- **Breaking**: Remove third-party integration identifiers, ad identifiers, ad consent / IAB TCF collection, general attribution / URL attribution / Play Install Referrer collection, and provider push token forwarding.
- Keep Apple Search Ads (`enableSearchAdsTracking()`, `getAsaDiagnostics()`, `getPendingAsaPurchaseEventCount()`, `getAsaFirstInstallOnDevice()`, `getAsaFirstInstallOnAccount()`), core purchases, subscriptions, entitlements, identity, custom attributes, and profile helpers.
- Pin iOS `AppActorPlugin 0.4.0` and Android `com.appactor:appactor-plugin:4.0.0`.

## 0.2.8

- Delegate `collectAttributionFromUrl()` natively through `collect_attribution_from_url` with automatic `1003` fallback for older native plugins.
- Add cross-SDK bridge contract tests (`contract/bridge.json`) verifying all 53 canonical integration identifiers, profile clearing, IAB TCF consent, and 22 attribution URL vectors.
- Pin iOS `AppActorPlugin 0.3.10` (IDFA deletion HoL protection and native URL attribution bridge) and Android `com.appactor:appactor-plugin:3.0.11` (native URL attribution bridge).

## 0.2.7

- Enable `collectIabTcfConsent()` on iOS and declare UserDefaults access in the privacy manifest. Keep the fallback for older native plugins.
- Pin iOS `AppActorPlugin 0.3.9` for in-memory IDFA delivery, ATT rechecks, first-install attribute transfer and project-scoped receipt storage.
- Pin Android `com.appactor:appactor-plugin:3.0.10` for advertising ID rotation, verified rejection handling, durable consent delivery, project isolation and R8 fixes.

## 0.2.6

- Updated native SDK pins to iOS `AppActorPlugin 0.3.7` (`AppActor 0.3.7`: project-scoped attribute queues, attribution length parity, `collectDeviceIdentifiers()` account-switch race guard, early ASA `installDate`, `ThisDeviceOnly` device Keychain marker) and Android `com.appactor:appactor-plugin:3.0.7` (`appactor-android 3.0.7`: zero-disk ad-ID alias protection, prior-account + single-attempt LAT revocation, and project-scoped queues).

## 0.2.5

- Updated native SDK pins to iOS `AppActorPlugin 0.3.6` (`AppActor 0.3.6`, with simplified `PrivacyInfo.xcprivacy`) and Android `com.appactor:appactor-plugin:3.0.6` (`appactor-android 3.0.6`, with `INTERNET` permission and R8 Full Mode Tink rules).
- Added 11 new `AppActorIntegrationIdentifier` keys (53 total wire keys matching iOS, Android, and API) and reserved support for the 7 new `$` system attributes.
- Added `setAdConsent({adUserData, adPersonalization, tcString})` and Android `collectIabTcfConsent()` (safe no-op on iOS/Web).
- Updated `fbclid -> fbc` attribution formatting to milliseconds (`fb.1.<ms>.<fbclid>`) and hardened invisible whitespace validation.

## 0.2.4

- Updated native SDK dependencies to iOS `AppActorPlugin 0.3.4` (`AppActor 0.3.4`) and Android `com.appactor:appactor-plugin:3.0.4` (`appactor-android 3.0.4`), resolving Android `CancellationException` bridge hangs, 3-day Play auto-refund edge cases, and iOS offline StoreKit / retry backoff issues.
- Restored surviving Flutter engine activities cleanly on multi-Activity LIFO detach instead of clearing `AppActorPlugin` to `null`.
- Replaced `dart:io` `Platform` checks across `lib/` with `defaultTargetPlatform`, wrapped platform/type bridge exceptions into structured `AppActorError` (`1097–1099`), and aligned `pubspec.yaml` (`sdk: ^3.0.0`, `flutter: '>=3.10.0'`).

## 0.2.3

- Updated native SDK dependencies to iOS `AppActorPlugin 0.3.3` (`AppActor 0.3.3`) and Android `com.appactor:appactor-plugin:3.0.3` (`appactor-android 3.0.3`).
- Added 33 integration identifier keys while preserving the original nine wire values.
- Added `collectAttributionFromUrl` for campaign parameters and TikTok, Google and Meta click IDs.
- Preserved `oneSignalPlayerId` as `onesignal_id` and added `oneSignalExternalId` as `onesignal_external_id`.
- Aligned campaign source fields and rejected invisible URL values. Stopped pending link writes on identity changes and continued campaign delivery after an individual identifier fails. Preserved raw Unicode alongside percent escapes.

## 0.2.2

- Updated native SDK dependencies to iOS `AppActorPlugin 0.3.2` (`AppActor 0.3.2`) and Android `com.appactor:appactor-plugin:3.0.2` (`appactor-android 3.0.2`), aligning plugin bridges with native DX cleanups while keeping the cross-platform wire contract unchanged.

## 0.2.1

- Updated native SDK dependencies to iOS `AppActorPlugin 0.3.1` (`AppActor 0.3.1`) and Android `com.appactor:appactor-plugin:3.0.1` (`appactor-android 3.0.1`), adding HMAC-signed `X-AppActor-Experiment-Sticky` header persistence/propagation across experiment evaluation, exposures, and anonymous-to-identified login handoffs, plus Android 5xx `Retry-After` parity.

## 0.2.0

- Changed, breaking: removed the 6 integration ID shortcut helpers (`setAppsflyerID`, `setAppsFlyerID`, `setAdjustID`, `setBranchID`, `setFirebaseAppInstanceID`, `setOneSignalID`) and 6 attribution shortcut helpers (`setMediaSource`, `setCampaign`, `setAdGroup`, `setAd`, `setKeyword`, `setCreative`), along with stale client-side custom attribution snapshot state (`attribution_helper_state.dart`). Use `setIntegrationIdentifier(...)` / `setCustomIntegrationIdentifier(...)` and `updateAttribution(...)` instead.
- Updated native SDK dependencies to iOS `AppActorPlugin 0.3.0` (`AppActor 0.3.0`) and Android `com.appactor:appactor-plugin:3.0.0` (`appactor-android 3.0.0`).

## 0.1.5

- Updated native iOS dependency to `AppActorPlugin 0.2.4` (and `AppActor 0.2.4`), simplifying Apple Search Ads attribution to the server-authoritative `POST /v1/asa/attribution` flow with cancellation and StoreKit 2 watcher race fixes.

## 0.1.4

- Added iOS **Swift Package Manager (SwiftPM)** support (`ios/appactor_flutter/Package.swift`), resolving `AppActorPlugin 0.2.3` from `https://github.com/appactor/appactor-ios.git` without requiring CocoaPods.
- Kept dual CocoaPods compatibility via `ios/appactor_flutter.podspec` pointing to `ios/appactor_flutter/Sources/appactor_flutter/` and bundling `PrivacyInfo.xcprivacy`.

## 0.1.3

- Updated native SDK dependencies to iOS `AppActorPlugin 0.2.3` and Android `com.appactor:appactor-plugin:2.4.5`.
- Added: `AppActorPurchaseStatus.queued` (`result.isQueued`) and `quantity` support on `purchasePackage(...)`.
- Added: `AppActorSubscriptionStatus.paused` and `AppActorSubscriptionStatus.onHold` enum parity, plus `AppActorPackage` App Review 3.1.2 trial/introductory/promotional offer and pricing phase metadata (`subscriptionPeriod`, `introductoryOffer`, `isEligibleForIntroOffer`, `promotionalOffers`, `pricingPhases`, `hasFreeTrial`).
- Changed: `AppActorOfferings.all` is keyed by `offeringKey`, `configure(...)` is non-blocking, and the Experiments API is simplified to cache-first `getExperiment(experimentKey)` / `getExperimentAssignment(experimentKey)` (with `target` and `isHoldout` exposed; removed `getCachedExperimentAssignment`, `refreshExperiments`, and `logExperimentExposure`).

## 0.1.2

- Added: `AppActorPackage.lookupKey` (parsed from the native `lookup_key` field, trimmed, `null` when absent/blank) and `AppActorOffering.packageForLookupKey(lookupKey)` for strict case-sensitive package lookup with no fallback to `id`, `packageType`, `productId`, or another package.
- Fixed: `getCachedOfferings()` now preserves cached offerings when the native payload contains `all` without a `current` key (for example when iOS omits a nil `current` offering).
- Updated native SDK dependencies to iOS `AppActorPlugin 0.2.2` and Android `com.appactor:appactor-plugin:2.4.4`, which carry package `lookupKey` end-to-end from the API through the offerings cache (bumping the cache schema so upgraded apps discard legacy keyless offerings caches cleanly) and plugin serialization.

## 0.1.1

- Updated the Android native dependency to `com.appactor:appactor-plugin:2.4.3`. It verifies signed responses with Tink instead of BouncyCastle, which fixes two Android build failures:
  - apps on AGP 8.11.x or older (Flutter 3.35–3.41 templates) failed with "2 files found with path 'META-INF/versions/9/OSGI-INF/MANIFEST.MF'";
  - apps with `android.enableJetifier=true` on AGP 8.9.1–8.12.x failed with "Unsupported class file major version 69".

  Apps that added a `packaging { resources { excludes += ... } }` workaround for the first one can remove it.
- Fixed: on Android, `originalPurchaseDate` was always null and `latestPurchaseDate` repeated `purchaseDate`. They now match iOS: `originalPurchaseDate` is the purchase date and `latestPurchaseDate` the last renewal.
- Fixed: AppActor events went silent in the app when a second Flutter engine started in the same process. On Android that happens as soon as `FirebaseMessaging.onBackgroundMessage` is registered; on iOS when flutter_local_notifications runs a background notification action. The second engine took over the events, so `onCustomerInfoUpdated`, `onDeferredPurchaseResolved` and `onReceiptPipelineEvent` stopped emitting. Every engine that uses AppActor now receives them. An engine that never calls AppActor, such as the FCM background isolate, gets none.
- Fixed: on iOS, a promoted purchase or win-back offer intent was lost if nothing listened to `onPurchaseIntent` when it arrived, for example when the app launched from the App Store and subscribes only on its paywall. Intents now wait for a listener (up to 10, each for the 5 minutes the native side keeps it), and `reset()` drops them.
- Changed: on iOS, the plugin now detaches when its Flutter engine is destroyed (add-to-app); before, the engine never told it. When the last engine goes, the native SDK buys a promoted purchase itself instead of the intent being lost.
- Changed, breaking for exhaustive switches: added `AppActorProductType.nonRenewingSubscription`. App Store non-renewing subscriptions used to come through as `unknown`. A `switch` over `AppActorProductType` that lists every case, without a default, stops compiling until it handles the new case. The value sits between `subscription` and `nonConsumable`, so the `index` of the ones after it moves up by one.

## 0.1.0

- Changed, breaking: the minimum is iOS 16 and Android minSdk 26 (Android 8.0), as the native SDKs now require. An app with a lower floor fails to build with this version until it raises its own.
- Updated the iOS native dependency to `AppActorPlugin 0.2.1` and the Android native dependency to `com.appactor:appactor-plugin:2.4.2`. They carry the 2026-09-26 audit fixes and the 2026-09-27 re-audit fixes. They check signed responses against the app's API key, so a proxy that swaps in another project's key can't unlock premium.
- Changed: some native error codes are more precise, and the Dart constants for them already exist:
  - a purchase whose receipt is queued for retry: 2012;
  - a second concurrent purchase: 2013;
  - a restore signature failure: 2015.
- Changed: on Android, `onCustomerInfoUpdated` no longer emits unchanged info. The first emission after an identity change still comes.

## 0.0.24

- Added: `AppActorOffering.offeringKey` (the dashboard lookup key), `AppActorOfferings.getOffering(offeringKey)` / `offerings['key']` / `allOfferings` (current first), and `AppActor.instance.getOffering(offeringKey)` to fetch and look up in one call.
- Added: `AppActor.instance.getExperiment(key)` returns an `AppActorExperiment` that is never null — `isEnrolled`, `variantKey`, `isVariant(key)`, `boolValue / stringValue / intValue / doubleValue(defaultValue:)`, and `experiment['key']` for JSON payloads. `getExperimentAssignment` is unchanged underneath.
- Removed: `AppActorOfferings.offeringByLookupKey` — use `getOffering(offeringKey)` (a one-line rename).
- Updated the iOS native dependency to `AppActorPlugin 0.1.13`: the launch sweep now posts every unfinished StoreKit transaction and finishes each after the server accepts it, so older renewals no longer accumulate in `Transaction.unfinished`; unverified unfinished transactions are finished immediately. The native SDKs also gained the same offerings/experiments API.
- Updated the Android native dependency to `com.appactor:appactor-plugin:2.3.15` (same offerings/experiments API on the native side).

## 0.0.23

- Updated the Android native dependency to `com.appactor:appactor-plugin:2.3.14`: Google Play subscription purchases that do not name an explicit offer now auto-apply the best eligible offer Play returns for the base plan (longest free trial, else cheapest introductory price, else the base plan) — matching RevenueCat / Adapty. The native SDK also now exposes the resolved offer's pricing phases so trial/intro pricing can be surfaced. iOS is unaffected.

## 0.0.22

- Updated the Android native dependency to `com.appactor:appactor-plugin:2.3.13`: a Google Play subscription that names a specific offer (e.g. a free trial) now falls back to the base plan when Play omits that offer for a returning / trial-ineligible user, so the user is charged the standard price instead of being unable to subscribe. iOS is unaffected.

## 0.0.21

- Updated native dependencies to carry the cold-start improvements: iOS `AppActorPlugin 0.1.12` and Android `com.appactor:appactor-plugin:2.3.12` (cache-first/offline entitlement seeding at launch; skipped redundant device-attribute sync).

## 0.0.20

- Updated native dependencies to carry the audit-revision fixes: iOS `AppActorPlugin 0.1.11` (flutter-6 non-subscription `original_transaction_identifier`; ios-7 StoreKit product-cache TTL) and Android `com.appactor:appactor-plugin:2.3.11` (android-7 receipt-queue quarantine; android-12 bridge threading; android-25 date dedup).

## 0.0.19

- Updated the Android native dependency to `com.appactor:appactor-plugin:2.3.10` (AppActorPaymentProcessor god-class decomposition; behavior-preserving, public API unchanged). iOS native dependency stays at `AppActorPlugin 0.1.10`.

## 0.0.18

- **Breaking:** removed `AppActorPackage.toPurchaseParams()` and its deprecated `toJson()` alias. The purchase wire payload is built from `package_id` (plus optional `offering_id` / `old_purchase_token` / `replacement_mode` / `quantity` / `placement`); the native SDK resolves `product_id` / `store` / `base_plan_id` / `offer_id` server-side. (audit finding flutter-9)
- Fixed: a failed optional Apple Search Ads enable inside `configure()` no longer rejects the `configure()` Future after the core native configure has already succeeded. (audit finding flutter-1)
- Raised the iOS deployment target to `15.1` (from `15.0`).
- Updated native SDK dependencies to iOS `AppActorPlugin 0.1.10` and Android `appactor-plugin 2.3.9`, delivering the iOS/Android audit fixes (ios-2/3/16/17/19, android-3/4/6/10/19) to Flutter consumers.

## 0.0.17

- Updated native SDK dependencies to Android `2.3.8` and iOS `0.1.9` for Apple renewal coalescing cleanup hardening and current Android publication metadata.

## 0.0.16

- Updated native SDK dependencies to Android `2.3.7` and iOS `0.1.8` for profile context identity-transition hardening.

## 0.0.15

- Documented that native iOS/Android SDKs now automatically sync privacy-safe profile context during `configure()`.
- Clarified that `collectDeviceIdentifiers()` remains the explicit opt-in path for additional native identifiers.
- Updated native SDK dependencies to Android `2.3.6` and iOS `0.1.7`.

## 0.0.14

- Updated native SDK dependencies to Android `2.3.5` and iOS `0.1.6` for quiet `syncPurchases` parity and app-open renewal coalescing.
- Documented `syncPurchases()` as the quiet sync API while keeping `drainReceiptQueueAndRefreshCustomer()` as the explicit queue-drain API.

## 0.0.13

- Added optional Flutter purchase placement forwarding for `purchasePackage`; null or blank placements are omitted from the native payload.
- Updated native SDK dependencies to Android `2.3.4` and iOS `0.1.5` for purchase placement support.

## 0.0.12

- Updated native SDK dependencies to Android `2.3.3` and iOS `0.1.4` for attribution helper null-clear parity and Android quantity validation.
- Added Flutter-side purchase quantity validation for values below `1` while keeping native platforms responsible for supported quantity limits.
- Documented Android's current quantity limit and expanded attribution helper null-clear coverage.

## 0.0.11

- Updated native SDK dependencies to Android `2.3.2` and iOS `0.1.3` for polished customer attributes, integration identifiers, attribution helpers, and typed date payload parity.
- Added RevenueCat-style convenience helpers such as `setAppsflyerID`, `setAdjustID`, `setMediaSource`, and `setCampaign`.
- Tightened Flutter attribute validation so nulls require `unsetAttribute`, mixed arrays are rejected, and date values use a typed envelope.

## 0.0.10

- Updated native SDK dependencies to Android `0.1.3` and iOS `0.1.2` for queued transaction update source-intent parity.

## 0.0.9

- Updated native SDK dependencies to Android `0.1.2` and iOS `0.1.1` for source intent receipt classification support.

## 0.0.8

- Updated native SDK dependencies to Android `0.1.1` and iOS `0.1.0`.
- Removed stale ASA diagnostics pending-user-id fields that are no longer emitted by the native iOS SDK.

## 0.0.7

- Updated the Android native dependency to `0.1.0`.
- Exposed optional package `price_amount_micros` parsing for Android price visibility while leaving iOS payloads compatible.

## 0.0.6

- Updated native SDK dependencies to `0.0.9` on Android Maven Central and iOS CocoaPods/SPM.
- Native: Android purchase lookup now resolves through `storeProductId` while preserving public product identifiers.
- Native: hardened identity-transition purchase update handling and remote config / experiment cache isolation.
- Native: iOS response signature checks now bind cacheable requests to the full path/query target.

## 0.0.5

- Updated native SDK dependencies to `0.0.8` on Android Maven Central and iOS CocoaPods/SPM.
- Breaking: removed `isConfigured()` to match the native plugin contract. `configure()` is now the readiness boundary and returns after native bootstrap completes.
- Added `configure(..., appUserId: ...)` so Flutter can start with an explicit identity or let native reuse/create the anonymous user during bootstrap.
- `configure()` now sends canonical nested `options.platform_info` metadata to the native plugins.

## 0.0.4

- Updated native SDK dependencies to 0.0.4 (Android Maven Central + iOS CocoaPods/SPM).
- Added `quietSyncPurchases()` and `drainReceiptQueueAndRefreshCustomer()` to match the new native plugin requests.
- `syncPurchases()` now follows native 0.0.4 behavior and drains the receipt queue before refreshing customer info.
- Refreshed README and example actions for the 0.0.4 purchase sync surface.

## 0.0.3

- Updated native SDK dependencies to 0.0.3 (Android Maven Central + iOS CocoaPods/SPM).
- Added `AppActorVerificationResult` enum — exposes server response signature verification status (`notRequested`, `verified`, `verifiedOnDevice`, `failed`).
- Added `verification` field to `AppActorCustomerInfo` and `AppActorOfferings`.
- Native: CDN-cacheable response signing (salt-based verification for offerings and remote config endpoints).
- Native: transient error cache fallback — network errors, 5xx, and rate-limit responses now return stale cache instead of failing.
- Native: always-network with ETag/304 optimization for `getCustomerInfo()` — removes stale cache window.
- Native: 304 cache miss recovery — retries without ETag instead of throwing.

## 0.0.2

- Updated native SDK dependencies to 0.0.2 (Android Maven Central + iOS CocoaPods/SPM).
- Added `offeringId` field to `AppActorPackage` for purchase analytics attribution.
- Native pipeline hardening: partial batch sync recovery, dead-letter retry at startup, identity transition buffer overflow handling.
- Native storage improvements: receipt queue persist failure recovery with graceful degradation.
- Native error reporting: structured rate-limit information (`scope`, `retryAfterSeconds`) now available on `AppActorError` — fields were already present in the Dart model since 0.0.1.
- iOS: fixed 304 cache inconsistency fallback and cross-user cache guard.

## 0.0.1

- Initial release of AppActor Flutter SDK.
