import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

import '../appactor.dart';
import '../appactor_platform.dart';
import '../internal/attribute_key_policy.dart';
import '../internal/attribution_url.dart';
import '../internal/method_names.dart';
import '../models/appactor_error.dart';
import '../models/attributes.dart';

extension AppActorAttributes on AppActor {
  /// Sets developer-defined custom attributes for the current AppActor user.
  ///
  /// Custom attributes are separate from AppActor system profile context,
  /// integration identifiers, and acquisition attribution. Use the dedicated
  /// profile, identifier, or attribution APIs for those reserved contexts.
  Future<void> setAttributes(Map<String, Object?> attributes) async {
    await AppActorPlatform.execute(MethodNames.setAttributes, {
      'attributes': _normalizeAttributes(attributes),
    });
  }

  /// Sets one developer-defined custom attribute.
  ///
  /// Passing `null` is rejected so removals stay explicit through
  /// [unsetAttribute].
  Future<void> setAttribute(String key, Object? value) async {
    _validateCustomKey(key);
    await AppActorPlatform.execute(MethodNames.setAttribute, {
      'key': key,
      'value': _normalizeAttributeValue(value),
    });
  }

  Future<void> unsetAttribute(String key) async {
    _validateCustomKey(key);
    await AppActorPlatform.execute(MethodNames.unsetAttribute, {'key': key});
  }

  /// Sets the reserved email profile attribute. Passing `null` clears it.
  Future<void> setEmail(String? email) async {
    if (email != null) _validateEmail(email);
    await AppActorPlatform.execute(MethodNames.setEmail, {'email': email});
  }

  /// Sets the reserved display-name profile attribute. Passing `null` clears it.
  Future<void> setDisplayName(String? displayName) async {
    await AppActorPlatform.execute(MethodNames.setDisplayName, {
      'display_name': displayName,
    });
  }

  /// Sets the reserved phone-number profile attribute. Passing `null` clears it.
  Future<void> setPhoneNumber(String? phoneNumber) async {
    if (phoneNumber != null) _validatePhoneNumber(phoneNumber);
    await AppActorPlatform.execute(MethodNames.setPhoneNumber, {
      'phone_number': phoneNumber,
    });
  }

  /// Sets the reserved push-token profile attribute. Passing `null` clears it.
  Future<void> setPushToken(String? pushToken) async {
    await AppActorPlatform.execute(MethodNames.setPushToken, {
      'push_token': pushToken,
    });
  }

  /// Updates only the supplied Google DMA and IAB TCF signals on iOS and Android.
  /// Null fields are unchanged. A TC string must be 1–1024 UTF-8 bytes without
  /// whitespace. Web validates the input without storing or sending it.
  Future<void> setAdConsent({
    bool? adUserData,
    bool? adPersonalization,
    String? tcString,
  }) async {
    if (tcString != null &&
        (tcString.isEmpty ||
            tcString.length > 1024 ||
            // Include Foundation's zero-width space and Kotlin's ASCII separators.
            RegExp(r'[\s\u001c-\u001f\u0085\u200b]').hasMatch(tcString) ||
            utf8.encode(tcString).length > 1024)) {
      throw ArgumentError(
        'tcString must be 1–1024 UTF-8 bytes without whitespace.',
      );
    }
    final params = {
      if (adUserData != null) 'ad_user_data': adUserData,
      if (adPersonalization != null) 'ad_personalization': adPersonalization,
      if (tcString != null) 'tc_string': tcString,
    };
    if (params.isEmpty || kIsWeb) return;
    await AppActorPlatform.execute(MethodNames.setAdConsent, params);
  }

  /// Reads IABTCF_TCString once from iOS or Android preferences.
  Future<void> collectIabTcfConsent() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    await AppActorPlatform.execute(MethodNames.collectIabTcfConsent);
  }

  /// Collects optional native device identifiers through the platform SDK.
  ///
  /// Privacy-safe profile context such as SDK version, app version, platform,
  /// device model, bundle/package ID, locale, and timezone is sent
  /// automatically during [configure]. Identifier collection stays opt-in.
  Future<void> collectDeviceIdentifiers() async {
    await AppActorPlatform.execute(MethodNames.collectDeviceIdentifiers);
  }

  /// Stores a reserved integration identifier such as AppsFlyer, Adjust, or
  /// Firebase App Instance ID.
  ///
  /// Integration identifiers are not custom attributes and are not attribution
  /// campaign fields.
  Future<void> setIntegrationIdentifier(
    AppActorIntegrationIdentifier type,
    String value,
  ) async {
    await setCustomIntegrationIdentifier(type.wireValue, value);
  }

  /// Clears a reserved integration identifier.
  Future<void> unsetIntegrationIdentifier(
    AppActorIntegrationIdentifier type,
  ) async {
    await unsetCustomIntegrationIdentifier(type.wireValue);
  }

  /// Stores a custom integration identifier type.
  ///
  /// Use this for provider-specific user/device IDs. Use [updateAttribution]
  /// for acquisition/campaign context.
  Future<void> setCustomIntegrationIdentifier(String type, String value) async {
    _validateIntegrationIdentifierType(type);
    _validateIntegrationIdentifierValue(value);
    await AppActorPlatform.execute(MethodNames.setIntegrationIdentifier, {
      'type': type,
      'value': value,
    });
  }

  /// Clears a custom integration identifier type.
  Future<void> unsetCustomIntegrationIdentifier(String type) async {
    _validateIntegrationIdentifierType(type);
    await AppActorPlatform.execute(MethodNames.setIntegrationIdentifier, {
      'type': type,
      'value': null,
    });
  }

  /// Collects supported campaign fields from a link supplied by the host app.
  /// A valid fbclid is kept in metadata and yields one timestamped fbc ID.
  Future<void> collectAttributionFromUrl(String url) async {
    if (url.isEmpty || url.length > 8192) return;
    final version = AppActorPlatform.identityVersion;
    try {
      await AppActorPlatform.execute(
          MethodNames.collectAttributionFromUrl, {'url': url});
      return;
    } on AppActorError catch (error) {
      if (error.code != 1003) rethrow;
    }
    // Older native plugins only support separate identifier and campaign writes.
    if (version != AppActorPlatform.identityVersion) return;
    final fields = parseAttributionUrl(url);
    if (fields.isEmpty) return;
    final identifiers = {
      for (final entry in fields.entries)
        if (clickKeys.contains(entry.key) && entry.key != 'fbclid')
          entry.key: entry.value,
      if (fields['fbclid'] case final String id)
        'fbc': 'fb.1.${DateTime.now().millisecondsSinceEpoch}.$id',
    };
    (Object, StackTrace)? failure;
    for (final entry in identifiers.entries) {
      if (version != AppActorPlatform.identityVersion) break;
      try {
        await setCustomIntegrationIdentifier(entry.key, entry.value);
      } catch (error, stack) {
        // A rejected ID must not discard the other IDs or the campaign.
        failure ??= (error, stack);
      }
    }
    final source = fields['utm_source'] ?? 'deep_link';
    if (version == AppActorPlatform.identityVersion) {
      await updateAttribution(
        AppActorAttribution.customProvider(
          'deep_link',
          source: source,
          network: source,
          providerName: source,
          medium: fields['utm_medium'],
          campaignId: fields['utm_id'],
          campaign: fields['utm_campaign'],
          keyword: fields['utm_term'],
          creative: fields['utm_content'],
          clickId: clickKeys.map((key) => fields[key]).nonNulls.firstOrNull,
          metadata: {if (fields['fbclid'] case final String id) 'fbclid': id},
        ),
      );
    }
    if (failure != null) Error.throwWithStackTrace(failure.$1, failure.$2);
  }

  /// Updates acquisition attribution through the native attribution route.
  ///
  /// This is intentionally separate from custom attributes and integration
  /// identifiers.
  Future<void> updateAttribution(AppActorAttribution attribution) async {
    final payload = attribution.toJson();
    await AppActorPlatform.execute(MethodNames.updateAttribution, payload);
  }
}

void _validateCustomKey(String key) {
  if (key.isEmpty) {
    throw ArgumentError.value(key, 'key', 'Attribute key cannot be empty.');
  }
  if (key.length > 64) {
    throw ArgumentError.value(
      key,
      'key',
      'Attribute keys can contain at most 64 characters.',
    );
  }
  if (!RegExp(r'^[A-Za-z0-9_.:-]+$').hasMatch(key)) {
    throw ArgumentError.value(
      key,
      'key',
      'Attribute keys may only contain letters, numbers, underscore, dot, colon, or dash.',
    );
  }
  if (key.startsWith(r'$')) {
    throw ArgumentError.value(
      key,
      'key',
      'Custom attribute keys cannot start with "\$".',
    );
  }
  if (key.toLowerCase().startsWith('appactor.')) {
    throw ArgumentError.value(
      key,
      'key',
      'Custom attribute keys cannot start with "appactor.".',
    );
  }
  if (key.toLowerCase().startsWith('integration.')) {
    throw ArgumentError.value(
      key,
      'key',
      'Integration identifiers must use setIntegrationIdentifier().',
    );
  }
  if (isLegacyProfileCurrentAlias(key)) {
    throw ArgumentError.value(
      key,
      'key',
      'Profile context fields are reserved for AppActor automatic profile context. Use a reserved helper instead.',
    );
  }
}

void _validateEmail(String email) {
  if (email.trim() != email || email.isEmpty) {
    throw ArgumentError.value(
      email,
      'email',
      'Email must not be empty or padded with whitespace.',
    );
  }
  if (utf8.encode(email).length > 320 ||
      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    throw ArgumentError.value(email, 'email', 'Email must be valid.');
  }
}

void _validatePhoneNumber(String phoneNumber) {
  if (phoneNumber.trim() != phoneNumber || phoneNumber.isEmpty) {
    throw ArgumentError.value(
      phoneNumber,
      'phoneNumber',
      'Phone number must not be empty or padded with whitespace.',
    );
  }
  final digitCount = RegExp(r'\d').allMatches(phoneNumber).length;
  if (utf8.encode(phoneNumber).length > 64 ||
      digitCount < 3 ||
      !RegExp(r'^[+0-9().\-\s]+$').hasMatch(phoneNumber)) {
    throw ArgumentError.value(
      phoneNumber,
      'phoneNumber',
      'Phone number must be valid.',
    );
  }
}

void _validateIntegrationIdentifierValue(String value) {
  if (value.trim() != value || value.isEmpty) {
    throw ArgumentError.value(
      value,
      'value',
      'Integration identifier value must not be empty or padded with whitespace.',
    );
  }
  if (utf8.encode(value).length > 1024) {
    throw ArgumentError.value(
      value,
      'value',
      'Integration identifier value must be at most 1024 bytes.',
    );
  }
}

void _validateIntegrationIdentifierType(String value) {
  if (value.trim() != value || value.isEmpty) {
    throw ArgumentError.value(
      value,
      'type',
      'Integration identifier type must not be empty or padded with whitespace.',
    );
  }
  if (value.length > 64) {
    throw ArgumentError.value(
      value,
      'type',
      'Integration identifier type can contain at most 64 characters.',
    );
  }
  if (!RegExp(r'^[A-Za-z0-9_.:-]+$').hasMatch(value)) {
    throw ArgumentError.value(
      value,
      'type',
      'Integration identifier type may only contain letters, numbers, underscore, dot, colon, or dash.',
    );
  }
  if (value.startsWith(r'$')) {
    throw ArgumentError.value(
      value,
      'type',
      'Integration identifier type cannot start with "\$".',
    );
  }
  if (value.toLowerCase().startsWith('appactor.')) {
    throw ArgumentError.value(
      value,
      'type',
      'Integration identifier type cannot start with "appactor.".',
    );
  }
}

Object _normalizeAttributeValue(Object? value, {String name = 'value'}) {
  if (value is AppActorAttributeValue) return value.toJson();
  if (value == null) {
    throw ArgumentError.value(
      value,
      name,
      'Attribute values cannot be null. Use unsetAttribute(key) to remove an attribute.',
    );
  }
  if (value is String || value is bool) return value;
  if (value is num) {
    if (!value.isFinite) {
      throw ArgumentError.value(
        value,
        name,
        'Attribute numbers must be finite.',
      );
    }
    return value;
  }
  if (value is DateTime) {
    return {'value': value.toUtc().toIso8601String(), 'valueType': 'date'};
  }
  if (value is Iterable) {
    final list = value.toList(growable: false);
    if (list.length > 20) {
      throw ArgumentError.value(
        value,
        name,
        'Attribute arrays can contain at most 20 items.',
      );
    }
    if (list.every((item) => item is String)) return list.cast<String>();
    if (list.every((item) => item is num && item.isFinite)) {
      return list.cast<num>();
    }
    if (list.every((item) => item is bool)) return list.cast<bool>();
    throw ArgumentError.value(
      value,
      name,
      'Attribute arrays must contain only strings, finite numbers, or booleans.',
    );
  }

  throw ArgumentError.value(
    value,
    name,
    'Expected a String, num, bool, DateTime, string/number/bool array, or AppActorAttributeValue.',
  );
}

Map<String, Object> _normalizeAttributes(Map<String, Object?> attributes) {
  return attributes.map((key, value) {
    _validateCustomKey(key);
    return MapEntry(
      key,
      _normalizeAttributeValue(value, name: 'attributes[$key]'),
    );
  });
}
