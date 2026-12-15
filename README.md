<h1 align="center" style="border-bottom: none">
<b>
    <a href="https://appactor.com">
        AppActor
    </a>
</b>
<br>In-App Purchase Infrastructure
<br>for Flutter
</h1>

<p align="center">
<a href="https://github.com/appactor/appactor-flutter/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg"></a>
<img src="https://img.shields.io/badge/iOS-16%2B-blue.svg">
<img src="https://img.shields.io/badge/Android-26%2B-green.svg">
<a href="https://pub.dev/packages/appactor_flutter"><img src="https://img.shields.io/badge/pub.dev-compatible-blue.svg"></a>
</p>

AppActor handles in-app purchases, subscriptions, and entitlements so you can focus on building your app. One SDK for both iOS and Android.

## Installation

```yaml
dependencies:
  appactor_flutter: ^0.2.8
```

### iOS (`Swift Package Manager` / `Podfile`)

`appactor_flutter` `0.2.0+` supports **Swift Package Manager (SPM)** out of the box (Flutter 3.24+): `AppActor` and `AppActorPlugin` (`0.3.10`) are resolved directly from GitHub with no `Podfile` configuration required.

For apps still using **CocoaPods** instead of Swift Package Manager, resolve `AppActor` and `AppActorPlugin` directly from GitHub in `ios/Podfile` (CocoaPods Trunk became read-only on December 2, 2026):

```ruby
pod 'AppActor', :git => 'https://github.com/appactor/appactor-ios.git', :tag => '0.3.10'
pod 'AppActorPlugin', :git => 'https://github.com/appactor/appactor-ios.git', :tag => '0.3.10'
```

## Quick Start

```dart
import 'package:appactor_flutter/appactor_flutter.dart';

// Configure once. Non-blocking on network I/O: initializes local state,
// disk caches, and store observers immediately while bootstrap sync runs
// in the background.
await AppActor.instance.configure(
  'pk_YOUR_API_KEY',
  // Optional: pass appUserId to start with an explicit identity.
  // Omit it to reuse a cached ID or create a new anonymous user.
  appUserId: 'user_123',
);

// Fetch offerings
final offerings = await AppActor.instance.getOfferings();

// Make a purchase
final result = await AppActor.instance.purchasePackage(
  offerings.current!.monthly!,
  placement: 'onboarding_paywall',
);
if (result.isPurchased) {
  // Server verified purchase; result.customerInfo is up to date.
} else if (result.isQueued) {
  // Store transaction succeeded locally and is queued for server verification
  // (e.g. transient network outage). Listen to onCustomerInfoUpdated for final state.
}
// Optional quantity must be at least 1. Android supports only quantity 1;
// higher quantities are rejected by the native bridge.
// Optional placement is omitted when null or blank.

// Check entitlements
final info = await AppActor.instance.getCustomerInfo();
final isPremium = info.hasActiveEntitlement('premium');
```

## Offerings & Experiments

```dart
// All offerings, or one by its offering key (the dashboard "lookup key").
// offerings.all is keyed by each offering's offeringKey (falling back to id).
final offerings = await AppActor.instance.getOfferings();
offerings.current;                          // the current offering
offerings.all;                              // Map<String, AppActorOffering> keyed by offeringKey
offerings.allOfferings;                     // List<AppActorOffering>, current first
offerings['onboarding'];                    // by offeringKey
offerings.offering('onboarding');           // by offeringKey or server id
final onboarding = await AppActor.instance.getOffering('onboarding'); // fetch + lookup in one call
final monthly = onboarding?.packageForLookupKey('pro_monthly');       // strict package lookup by lookupKey

// Subscription period, introductory/promotional offers, and Play pricing phases
if (monthly != null) {
  monthly.subscriptionPeriod;               // e.g. 1 month
  monthly.hasFreeTrial;                     // cross-platform free-trial check
  monthly.introductoryOffer;                // iOS & Android intro offer metadata
  monthly.isEligibleForIntroOffer;          // eligibility flag
  monthly.promotionalOffers;                // iOS promotional offers
  monthly.pricingPhases;                    // Android Google Play pricing phases
}

// Experiments — never null, so no null-checks (cache-first with automatic
// batch evaluation and deduped exposure reporting in the native SDK)
final paywall = await AppActor.instance.getExperiment('paywall_test');
if (paywall.isVariant('annual_first')) showAnnualFirst();
paywall.variantKey;                         // 'control', 'annual_first', … or null when not enrolled
paywall.target;                             // optional offering / screen / remote_config target
paywall.isHoldout;                          // true when assigned to a holdout group

final showOnboarding = (await AppActor.instance.getExperiment('has_onboard'))
    .boolValue(defaultValue: true);
final title = (await AppActor.instance.getExperiment('onboarding_flow'))['title'] as String? ?? 'Welcome';
```

## Customer Attributes

```dart
await AppActor.instance.setAttributes({
  'favorite_category': 'watch_faces',
  'signup_source': const AppActorAttributeValue.string('spring_campaign'),
  'last_seen': AppActorAttributeValue.dateTime(DateTime.now()),
  'feature_flags': const AppActorAttributeValue.boolList([true, false]),
});

await AppActor.instance.setEmail('user@example.com');
await AppActor.instance.setDisplayName('Ada Lovelace');
await AppActor.instance.setIntegrationIdentifier(
  AppActorIntegrationIdentifier.appsFlyerId,
  'af-user-123',
);
await AppActor.instance.setIntegrationIdentifier(
  AppActorIntegrationIdentifier.adjustId,
  'adjust-user-123',
);

await AppActor.instance.updateAttribution(
  const AppActorAttribution(
    provider: AppActorAttributionProvider.adjust,
    status: AppActorAttributionStatus.nonOrganic,
    source: 'facebook',
    campaign: 'spring_sale',
  ),
);
```

`setAttribute()` and `setAttributes()` are for developer-defined custom
attributes only. Custom keys cannot use `$`, `appactor.`, or `integration.`
reserved prefixes. `DateTime` values are sent as a typed date envelope, boolean
arrays are supported, and `null` values are rejected; call
`unsetAttribute(key)` to remove a custom attribute.

Profile helpers such as `setEmail()`, `setDisplayName()`, `setPhoneNumber()`,
and `setPushToken()` use native reserved profile routes. Native iOS/Android
automatically send privacy-safe SDK/device context during `configure()`, such
as platform, app version, SDK version, device model, bundle/package ID, locale,
and timezone. `collectDeviceIdentifiers()` remains opt-in for additional
identifiers.

Integration identifiers and attribution are separate surfaces. Use
`setIntegrationIdentifier()`, `unsetIntegrationIdentifier()`,
`setCustomIntegrationIdentifier()`, and `unsetCustomIntegrationIdentifier()`
for external user or device IDs, and use `updateAttribution()` for campaign
and acquisition context.

### Advertising consent

Requires iOS `AppActorPlugin` 0.3.5+ and Android `appactor-plugin` 3.0.5+ (bundled by default in `0.2.8` via iOS `0.3.10` and Android `3.0.11`).

```dart
await AppActor.instance.setAdConsent(adUserData: false, adPersonalization: false);
await AppActor.instance.collectIabTcfConsent();
```

Pass the user's Google DMA choices and optional IAB TCF v2 `tcString` to
`setAdConsent`. Omitted or null fields stay unchanged. A TC string must
contain 1–1024 UTF-8 bytes and no whitespace. On iOS and Android,
`collectIabTcfConsent()` reads `IABTCF_TCString` from default preferences
once per call. With AppActorPlugin 0.3.7, the iOS bridge forwards the TC
string through `setAdConsent`. Newer plugins can read it directly.
On web, both methods skip storage and transmission. Input validation still applies.

### Campaign links and integration IDs

Pass a trusted incoming link to `await AppActor.instance.collectAttributionFromUrl(url)` after consent.
The helper reads only the query. It saves `ttclid`, `gclid`, `gbraid` and
`wbraid` as integration IDs. The first available ID in that order, then
`fbclid`, becomes `click_id`. The raw `fbclid` is kept in attribution
metadata. A valid `fbclid` also creates one `fbc` integration ID in the
format `fb.1.<timestampMs>.<fbclid>` using Unix time in milliseconds.

`utm_source`, `utm_medium`, `utm_campaign`, `utm_term`, `utm_content` and
`utm_id` map to source, medium, campaign, keyword, creative and campaign ID.
The provider is `deep_link`. The first valid `utm_source` sets `source`,
`network` and `provider_name`, with `deep_link` as the fallback. The first
valid value wins per key. Empty values, control characters, zero-width spaces,
byte order marks and oversized values are skipped. Limits in UTF-16 units
are 8192 per link, 64 for source, 120 for campaign ID and 255 for other
values. No full URL or IP is sent.

`AppActorIntegrationIdentifier` supports 53 keys. `oneSignalPlayerId` still sends
`onesignal_id`. Use `oneSignalExternalId` for `onesignal_external_id`.
Await link collection before switching users. A reset, login, logout or new
configuration on this instance stops the remaining writes. If an ID write
fails, the helper still attempts the other IDs and campaign for the same
user and reports the error. The helper works with the current native pins.
Additional device IDs from `collectDeviceIdentifiers()` require
the updated native plugins. On iOS, IDFA requires existing ATT authorization
and host-loaded AppTrackingTransparency and AdSupport. On Android, GAID and
App Set ID require their respective optional Play Services libraries.

## Purchase Sync

```dart
// Quiet store sync without draining the local receipt queue.
final refreshed = await AppActor.instance.syncPurchases();

// Deprecated alias for syncPurchases().
final quiet = await AppActor.instance.quietSyncPurchases();

// Explicit queue-drain API exposed by the native plugins.
final drained = await AppActor.instance.drainReceiptQueueAndRefreshCustomer();
```

## Platform Notes

- `configure()` is non-blocking on network I/O: it initializes local caches and store observers immediately and runs network bootstrap/sync in the background.
- `purchasePackage()` can return `AppActorPurchaseStatus.queued` (`result.isQueued`) when a store transaction succeeded locally and is queued for backend verification.
- Pass `appUserId:` to `configure()` if you want to start with a known user ID.
- Call `enableSearchAdsTracking()` before `configure()` if you use Apple Search Ads attribution on iOS.
- Call `enableInstallReferrer()` after `configure()` if you want Google Play Install Referrer support on Android.
- iOS-only APIs such as `presentOfferCodeRedeemSheet()`, `getAsaDiagnostics()`, and `purchaseFromIntent()` throw `UnsupportedError` on non-iOS platforms.

## Documentation

- [Customer attributes and profile context](doc/customer-attributes.md)

Visit [appactor.com/docs](https://appactor.com/docs) for full documentation.

## Contributing

- Open an issue for bug reports or feature requests
- Email us at [sdk@appactor.com](mailto:sdk@appactor.com)

## License

MIT License. See [LICENSE](LICENSE) for details.
