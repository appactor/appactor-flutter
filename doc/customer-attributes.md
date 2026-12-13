# Customer Attributes And Profile Context

The Flutter SDK exposes the same attributes surface as the native iOS and
Android SDKs, but the backend stores different kinds of profile data on
different paths.

## Developer Custom Attributes

Use `setAttribute()`, `setAttributes()`, and `unsetAttribute()` for attributes
defined by the app developer:

```dart
await AppActor.instance.setAttributes({
  'plan': 'pro',
  'trial': true,
  'last_seen': AppActorAttributeValue.dateTime(DateTime.now()),
  'flags': const AppActorAttributeValue.boolList([true, false]),
});

await AppActor.instance.unsetAttribute('legacy_plan');
```

Custom attributes must use plain custom keys. Do not use `$`, `appactor.`, or
`integration.` prefixes here. `null` is rejected on custom writes so deletes stay
explicit through `unsetAttribute()`.

Supported custom values are strings, finite numbers, booleans, dates, and flat
string/number/boolean arrays. Date values are encoded as:

```json
{ "value": "2026-05-16T12:00:00.000Z", "valueType": "date" }
```

## Reserved Profile Helpers

Use the profile helper methods for AppActor-owned profile fields:

```dart
await AppActor.instance.setEmail('user@example.com');
await AppActor.instance.setDisplayName('Ada Lovelace');
await AppActor.instance.setPhoneNumber('+15551234567');
await AppActor.instance.setPushToken('push-token');
```

Passing `null` to the nullable profile helpers clears that reserved profile
field. Native iOS/Android automatically send privacy-safe SDK/device context
during `configure()`, including platform, app version, SDK version, OS version,
device model, bundle/package ID, locale, and timezone. The backend partitions
hot system fields into `profile_current`; they are not developer custom
attributes. `collectDeviceIdentifiers()` remains opt-in for additional native
identifiers.

## Integration Identifiers

`AppActorIntegrationIdentifier.oneSignalPlayerId` still sends `onesignal_id`.
Use `AppActorIntegrationIdentifier.oneSignalExternalId` for `onesignal_external_id`.
The enum now covers 42 wire keys.

Use `setIntegrationIdentifier()`, `unsetIntegrationIdentifier()`,
`setCustomIntegrationIdentifier()`, and `unsetCustomIntegrationIdentifier()` for
external user or device IDs:

```dart
await AppActor.instance.setIntegrationIdentifier(
  AppActorIntegrationIdentifier.adjustId,
  'adjust-user-123',
);
await AppActor.instance.setIntegrationIdentifier(
  AppActorIntegrationIdentifier.firebaseAppInstanceId,
  'firebase-instance-id',
);
await AppActor.instance.setCustomIntegrationIdentifier(
  'kochava_device_id',
  'device-123',
);
await AppActor.instance.unsetIntegrationIdentifier(
  AppActorIntegrationIdentifier.adjustId,
);
```

These values are routed to the integration identifier backend path, not the
custom attribute path.

## Attribution

Pass the incoming link string to `await AppActor.instance.collectAttributionFromUrl(url)`.
The helper forwards only recognized values through the existing identifier and
attribution calls. Await it before changing the current user.

Use `updateAttribution()` for acquisition and campaign context:

```dart
await AppActor.instance.updateAttribution(
  const AppActorAttribution(
    provider: AppActorAttributionProvider.adjust,
    status: AppActorAttributionStatus.nonOrganic,
    source: 'facebook',
    campaign: 'spring_sale',
    campaignName: 'spring_sale',
  ),
);
```

`updateAttribution()` sends the attribution snapshot directly through the
native attribution route, separate from custom attributes and integration
identifiers.
