import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appactor_flutter/appactor_flutter.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final contract = jsonDecode(File('contract/bridge.json').readAsStringSync())
      as Map<String, dynamic>;
  const channel = MethodChannel('appactor_flutter');
  final recordedCalls = <MethodCall>[];

  Future<dynamic> handleCall(MethodCall call) async {
    if (call.method != 'execute') return null;

    final args = Map<String, dynamic>.from(call.arguments as Map);
    final method = args['method'] as String;
    if (method == 'collect_attribution_from_url') {
      return jsonEncode({
        'error': {'code': 1003, 'message': 'Unknown method'}
      });
    }
    recordedCalls.add(call);
    if (method == 'log_in') {
      return jsonEncode({
        'success': {'app_user_id': 'identified_user'},
      });
    }
    if (method == 'log_out') {
      return jsonEncode({
        'success': {'value': true},
      });
    }
    return jsonEncode({'success': null});
  }

  List<String> wireMethods() {
    return recordedCalls
        .map((call) => Map<String, dynamic>.from(call.arguments as Map))
        .map((args) => args['method'] as String)
        .toList();
  }

  Map<String, dynamic> executePayloadFor(String method) {
    final args = recordedCalls
        .map((call) => Map<String, dynamic>.from(call.arguments as Map))
        .firstWhere((entry) => entry['method'] == method);
    return jsonDecode(args['json'] as String) as Map<String, dynamic>;
  }

  List<Map<String, dynamic>> executePayloadsFor(String method) {
    return recordedCalls
        .map((call) => Map<String, dynamic>.from(call.arguments as Map))
        .where((entry) => entry['method'] == method)
        .map(
          (entry) =>
              jsonDecode(entry['json'] as String) as Map<String, dynamic>,
        )
        .toList();
  }

  setUp(() async {
    recordedCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handleCall);
    await AppActor.instance.reset();
    recordedCalls.clear();
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
      'sends only supplied consent signals and collects TCF on iOS and Android',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await AppActor.instance.setAdConsent();
    await AppActor.instance.setAdConsent(adUserData: null, tcString: null);
    expect(recordedCalls, isEmpty);
    await AppActor.instance.collectIabTcfConsent();
    await AppActor.instance.setAdConsent(
      adUserData: false,
      adPersonalization: true,
      tcString: 'abc.DEF-1',
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await AppActor.instance
        .setAdConsent(adPersonalization: false, tcString: null);
    await AppActor.instance.collectIabTcfConsent();
    if (kIsWeb) {
      expect(recordedCalls, isEmpty);
      return;
    }
    expect(wireMethods(), [
      'collect_iab_tcf_consent',
      'set_ad_consent',
      'set_ad_consent',
      'collect_iab_tcf_consent',
    ]);
    expect(executePayloadsFor('set_ad_consent'), [
      {
        'ad_user_data': false,
        'ad_personalization': true,
        'tc_string': 'abc.DEF-1'
      },
      {'ad_personalization': false},
    ]);
    expect(executePayloadsFor('collect_iab_tcf_consent'), [{}, {}]);
  });

  test('validates the entire consent update before sending it', () async {
    for (final value in [
      '',
      ' ',
      ' a',
      'a ',
      'a b',
      'a\nb',
      'a\u00a0b',
      'a\u0085b',
      'a\u200bb',
      'a\u001cb',
      'a\u001db',
      'a\u001eb',
      'a\u001fb',
      'é' * 513
    ]) {
      await expectLater(
        AppActor.instance.setAdConsent(adUserData: true, tcString: value),
        throwsArgumentError,
      );
    }
    expect(() => AppActor.instance.setAdConsent(adUserData: 'true' as dynamic),
        throwsA(isA<TypeError>()));
    expect(recordedCalls, isEmpty);
    await AppActor.instance.setAdConsent(tcString: 'é' * 512);
    if (kIsWeb) {
      expect(recordedCalls, isEmpty);
    } else {
      expect(executePayloadFor('set_ad_consent'), {'tc_string': 'é' * 512});
    }
  });

  test('system keys stay reserved while unprefixed custom keys still work',
      () async {
    final attributes = {
      for (final key in [
        'manufacturer',
        'osBuild',
        'osApiLevel',
        'limitAdTracking',
        'tcString',
        'adUserData',
        'adPersonalization'
      ])
        key: 'custom',
    };
    for (final key in attributes.keys) {
      await expectLater(AppActor.instance.setAttribute('\$$key', 'custom'),
          throwsArgumentError);
    }
    expect(recordedCalls, isEmpty);
    await AppActor.instance.setAttributes(attributes);
    expect(executePayloadFor('set_attributes'), {'attributes': attributes});
  });

  test('round trips every wire key through the method channel', () async {
    final expected = (contract['identifiers'] as List).cast<String>();
    expect(expected, hasLength(53));
    expect(
      AppActorIntegrationIdentifier.values.map((e) => e.wireValue),
      expected,
    );
    for (final id in AppActorIntegrationIdentifier.values) {
      expect(AppActorIntegrationIdentifier.fromString(id.name), id);
      expect(AppActorIntegrationIdentifier.fromString(id.wireValue), id);
      await AppActor.instance.setIntegrationIdentifier(id, 'id');
    }
    expect(executePayloadsFor(contract['identifierMethod'] as String), [
      for (final wire in expected) {'type': wire, 'value': 'id'},
    ]);
  });

  test('matches native null clears, consent, URL and error envelopes',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final calls = <Map<String, dynamic>>[];
    int? error;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map;
      calls.add({
        'method': args['method'],
        'payload': jsonDecode(args['json'] as String)
      });
      return jsonEncode(error == null
          ? {'success': true}
          : {
              'error': {'code': error, 'message': 'Plugin error'}
            });
    });
    final sdk = AppActor.instance;
    await sdk.setEmail(null);
    await sdk.setDisplayName(null);
    await sdk.setPhoneNumber(null);
    await sdk.setPushToken(null);
    await sdk.collectIabTcfConsent();
    final url = contract['calls'][5]['payload']['url'] as String;
    await sdk.collectAttributionFromUrl(url);
    expect(calls, contract['calls']);
    error = 1002;
    await expectLater(sdk.collectAttributionFromUrl(url),
        throwsA(isA<AppActorError>().having((e) => e.code, 'code', 1002)));
    expect(calls, hasLength(7));
    for (final entry in contract['errors'] as List) {
      error = entry['code'] as int;
      await expectLater(sdk.setEmail(null),
          throwsA(isA<AppActorError>().having((e) => e.code, 'code', error)));
    }
  });

  test('legacy fallback follows native URL limits and click priority',
      () async {
    for (final entry in contract['urls'] as List) {
      recordedCalls.clear();
      final url = (entry['url'] as String) + 'x' * (entry['pad'] as int);
      await AppActor.instance.collectAttributionFromUrl(url);
      if (!(entry['accepted'] as bool)) {
        expect(recordedCalls, isEmpty);
        continue;
      }
      final payload = executePayloadsFor('update_attribution').single;
      expect(payload['click_id'], entry['clickId']);
      expect(payload['campaign'], entry['campaign']);
    }
  });

  test('dispatches only valid click IDs and campaign fields', () async {
    await AppActor.instance.collectAttributionFromUrl(
      "app://open?ttclid=&gclid=%0A&fbclid=%ZZ&gbraid=${'x' * 256}#?gclid=x",
    );
    expect(recordedCalls, isEmpty);
    final before = DateTime.now().millisecondsSinceEpoch;
    await AppActor.instance.collectAttributionFromUrl(
      'app://open?ttclid=t&gclid=g&gclid=later&gbraid=b&wbraid=w&fbclid=f&fbclid=later&fbc=ignored'
      '&utm_source=shop&utm_medium=cpc&utm_campaign=Big+Sale&utm_term=caf%C3%A9&utm_content=ad&utm_id=42&ip=ignored',
    );
    expect(executePayloadsFor('set_integration_identifier'), [
      {'type': 'ttclid', 'value': 't'},
      {'type': 'gclid', 'value': 'g'},
      {'type': 'gbraid', 'value': 'b'},
      {'type': 'wbraid', 'value': 'w'},
      {'type': 'fbc', 'value': matches(r'^fb\.1\.\d{13}\.f$')},
    ]);
    final fbc = executePayloadsFor('set_integration_identifier').last['value']
        as String;
    expect(int.parse(fbc.split('.')[2]),
        inInclusiveRange(before, DateTime.now().millisecondsSinceEpoch));
    expect(executePayloadFor('update_attribution'), {
      'provider': 'deep_link',
      'network': 'shop',
      'provider_name': 'shop',
      'source': 'shop',
      'medium': 'cpc',
      'campaign': 'Big Sale',
      'keyword': 'café',
      'creative': 'ad',
      'campaign_id': '42',
      'click_id': 't',
      'metadata': {'fbclid': 'f'},
    });
  });

  test(
    'accepts raw Unicode and mixed escapes and rejects invisible fields',
    () async {
      await AppActor.instance.collectAttributionFromUrl(
        'app://x?utm_campaign=yaz_kampanyası+🔥%20café&utm_term=%EF%BB%BF&utm_source=%E2%80%8B&fbclid=f',
      );
      expect(executePayloadFor('update_attribution'), {
        'provider': 'deep_link',
        'network': 'deep_link',
        'source': 'deep_link',
        'provider_name': 'deep_link',
        'campaign': 'yaz_kampanyası 🔥 café',
        'click_id': 'f',
        'metadata': {'fbclid': 'f'},
      });
      await AppActor.instance.collectAttributionFromUrl(
        'app://x?wbraid=w&gbraid=b&gclid=g&utm_source=google',
      );
      final last = executePayloadsFor('update_attribution').last;
      expect(last['click_id'], 'g');
      expect(last['network'], 'google');
      expect(last['provider_name'], 'google');
    },
  );

  test('respects URL and field boundaries', () async {
    for (final entry in {
      'utm_source': 64,
      'utm_id': 120,
      'fbclid': 255,
    }.entries) {
      final url = 'app://o?${entry.key}=${"x" * entry.value}';
      await AppActor.instance.collectAttributionFromUrl(url);
      await AppActor.instance.collectAttributionFromUrl('${url}x');
    }
    final url = 'app://o?fbclid=f#'.padRight(8192, 'x');
    await AppActor.instance.collectAttributionFromUrl(url);
    await AppActor.instance.collectAttributionFromUrl('${url}x');
    expect(wireMethods(), [
      'update_attribution',
      'update_attribution',
      'set_integration_identifier',
      'update_attribution',
      'set_integration_identifier',
      'update_attribution',
    ]);
  });

  for (final change in {
    'reset': AppActor.instance.reset,
    'log_in': () => AppActor.instance.logIn('other'),
    'log_out': AppActor.instance.logOut,
    'configure': () => AppActor.instance.configure('pk_test'),
  }.entries) {
    test('${change.key} stops fbc and attribution for an older link', () async {
      final resume = Completer<void>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        final result = await handleCall(call);
        if (recordedCalls.isEmpty) await resume.future;
        return result;
      });
      final collecting = AppActor.instance.collectAttributionFromUrl(
        'app://o?gclid=g&fbclid=f',
      );
      await change.value();
      resume.complete();
      await collecting;
      expect(wireMethods(), [change.key]);
    });
  }

  test(
    'a failed ID is reported after sending the other ID and campaign',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        final result = await handleCall(call);
        if (recordedCalls.length == 1) {
          throw PlatformException(code: 'failed');
        }
        return result;
      });
      await expectLater(
        AppActor.instance.collectAttributionFromUrl('app://o?gclid=g&gbraid=b'),
        throwsA(
            isA<AppActorError>().having((e) => e.detail, 'detail', 'failed')),
      );
      expect(wireMethods(), [
        'set_integration_identifier',
        'set_integration_identifier',
        'update_attribution',
      ]);
    },
  );

  test(
    'setAttributes normalizes values and uses the set_attributes wire method',
    () async {
      await AppActor.instance.setAttributes({
        'plan': const AppActorAttributeValue.string('pro'),
        'age': const AppActorAttributeValue.number(42),
        'trial': const AppActorAttributeValue.boolean(true),
        'categories': const AppActorAttributeValue.stringList([
          'watch_faces',
          'widgets',
        ]),
        'flags': const AppActorAttributeValue.boolList([true, false]),
        'last_seen': DateTime.utc(2026, 5, 16, 12),
      });

      expect(wireMethods(), ['set_attributes']);
      expect(executePayloadFor('set_attributes'), {
        'attributes': {
          'plan': 'pro',
          'age': 42,
          'trial': true,
          'categories': ['watch_faces', 'widgets'],
          'flags': [true, false],
          'last_seen': {
            'value': '2026-05-16T12:00:00.000Z',
            'valueType': 'date',
          },
        },
      });
    },
  );

  test(
    'DateTime and bool-list values keep backend-compatible envelopes',
    () async {
      await AppActor.instance.setAttribute(
        'last_seen',
        DateTime.parse('2026-05-16T15:00:00+03:00'),
      );
      await AppActor.instance.setAttribute(
        'created_at',
        AppActorAttributeValue.dateTime(DateTime.utc(2026, 5, 16, 12, 30)),
      );
      await AppActor.instance.setAttribute(
        'flags',
        const AppActorAttributeValue.boolList([true, false, true]),
      );

      final payloads = executePayloadsFor('set_attribute');
      expect(payloads[0], {
        'key': 'last_seen',
        'value': {'value': '2026-05-16T12:00:00.000Z', 'valueType': 'date'},
      });
      expect(payloads[1], {
        'key': 'created_at',
        'value': {'value': '2026-05-16T12:30:00.000Z', 'valueType': 'date'},
      });
      expect(payloads[2], {
        'key': 'flags',
        'value': [true, false, true],
      });
    },
  );

  test(
    'single attribute APIs use custom key validation and expected payloads',
    () async {
      await AppActor.instance.setAttribute('tier', 'gold');
      await AppActor.instance.unsetAttribute('legacy_tier');

      expect(wireMethods(), ['set_attribute', 'unset_attribute']);
      expect(executePayloadFor('set_attribute'), {
        'key': 'tier',
        'value': 'gold',
      });
      expect(executePayloadFor('unset_attribute'), {'key': 'legacy_tier'});
    },
  );

  test('custom attributes reject nullable values before native call', () async {
    expect(
      AppActor.instance.setAttribute('nickname', null),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttributes({'nickname': null}),
      throwsA(isA<ArgumentError>()),
    );
    expect(recordedCalls, isEmpty);
  });

  test('profile and device helpers use native bridge methods', () async {
    await AppActor.instance.setEmail('user@example.com');
    await AppActor.instance.setDisplayName('Ada Lovelace');
    await AppActor.instance.setPhoneNumber('+15551234567');
    await AppActor.instance.setPushToken('push-token-123');
    await AppActor.instance.collectDeviceIdentifiers();

    expect(wireMethods(), [
      'set_email',
      'set_display_name',
      'set_phone_number',
      'set_push_token',
      'collect_device_identifiers',
    ]);
    expect(executePayloadFor('set_email'), {'email': 'user@example.com'});
    expect(executePayloadFor('set_display_name'), {
      'display_name': 'Ada Lovelace',
    });
    expect(executePayloadFor('set_phone_number'), {
      'phone_number': '+15551234567',
    });
    expect(executePayloadFor('set_push_token'), {
      'push_token': 'push-token-123',
    });
    expect(executePayloadFor('collect_device_identifiers'), isEmpty);

    expect(
      AppActor.instance.setEmail('bad-email'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setPhoneNumber('abc'),
      throwsA(isA<ArgumentError>()),
    );
  });

  test(
    'integration identifiers and attribution serialize wire values',
    () async {
      await AppActor.instance.setIntegrationIdentifier(
        AppActorIntegrationIdentifier.appsFlyerId,
        'af-user-123',
      );
      await AppActor.instance.setIntegrationIdentifier(
        AppActorIntegrationIdentifier.adjustId,
        'adj-user-123',
      );
      await AppActor.instance.updateAttribution(
        AppActorAttribution(
          provider: AppActorAttributionProvider.appleSearchAds,
          status: AppActorAttributionStatus.nonOrganic,
          campaignId: 'campaign-1',
          adGroupId: 'adgroup-1',
          network: 'apple_search_ads',
          source: 'search',
          campaign: 'spring',
          adGroup: 'brand',
          attributedAt: DateTime.utc(2026, 5, 16, 13, 30),
          metadata: const {'source': 'flutter'},
        ),
      );

      expect(wireMethods(), [
        'set_integration_identifier',
        'set_integration_identifier',
        'update_attribution',
      ]);
      expect(executePayloadsFor('set_integration_identifier'), [
        {'type': 'appsflyer_id', 'value': 'af-user-123'},
        {'type': 'adjust_adid', 'value': 'adj-user-123'},
      ]);
      expect(executePayloadFor('update_attribution'), {
        'provider': 'apple_search_ads',
        'status': 'non_organic',
        'campaign_id': 'campaign-1',
        'ad_group_id': 'adgroup-1',
        'network': 'apple_search_ads',
        'source': 'search',
        'campaign': 'spring',
        'ad_group': 'brand',
        'attributed_at': '2026-05-16T13:30:00.000Z',
        'metadata': {'source': 'flutter'},
      });
    },
  );

  test(
    'integration identifiers reject invalid values before native call',
    () async {
      expect(
        AppActor.instance.setIntegrationIdentifier(
          AppActorIntegrationIdentifier.appsFlyerId,
          ' padded',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        AppActor.instance.setIntegrationIdentifier(
          AppActorIntegrationIdentifier.adjustId,
          'x' * 1025,
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        AppActor.instance.setCustomIntegrationIdentifier(
          'appactor.id',
          'val-123',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        AppActor.instance.unsetCustomIntegrationIdentifier(r'$adjust_id'),
        throwsA(isA<ArgumentError>()),
      );
      expect(recordedCalls, isEmpty);
    },
  );

  test(
    'integration identifiers can be cleared through the native bridge',
    () async {
      await AppActor.instance.unsetIntegrationIdentifier(
        AppActorIntegrationIdentifier.adjustId,
      );
      await AppActor.instance.unsetCustomIntegrationIdentifier(
        'kochava_device_id',
      );

      expect(wireMethods(), [
        'set_integration_identifier',
        'set_integration_identifier',
      ]);
      expect(executePayloadsFor('set_integration_identifier'), [
        {'type': 'adjust_adid', 'value': null},
        {'type': 'kochava_device_id', 'value': null},
      ]);
    },
  );

  test(
    'custom integration identifiers and attribution providers are supported',
    () async {
      await AppActor.instance.setCustomIntegrationIdentifier(
        'kochava_device_id',
        'device-123',
      );
      await AppActor.instance.updateAttribution(
        AppActorAttribution.customProvider(
          'singular',
          campaignName: 'spring_sale',
          campaign: 'spring_sale',
        ),
      );

      expect(executePayloadFor('set_integration_identifier'), {
        'type': 'kochava_device_id',
        'value': 'device-123',
      });
      expect(executePayloadFor('update_attribution'), {
        'provider': 'singular',
        'campaign_name': 'spring_sale',
        'campaign': 'spring_sale',
      });
    },
  );

  test(
    'updateAttribution sends each payload without client-side snapshot merging',
    () async {
      await AppActor.instance.updateAttribution(
        const AppActorAttribution(
          provider: AppActorAttributionProvider.appsFlyer,
          source: 'facebook',
          campaign: 'spring_sale',
        ),
      );
      await AppActor.instance.logIn('identified_user');
      await AppActor.instance.updateAttribution(
        const AppActorAttribution(
          provider: AppActorAttributionProvider.custom,
          providerName: 'tiktok',
          network: 'tiktok',
        ),
      );

      expect(wireMethods(), [
        'update_attribution',
        'log_in',
        'update_attribution',
      ]);
      expect(executePayloadsFor('update_attribution'), [
        {
          'provider': 'appsflyer',
          'source': 'facebook',
          'campaign': 'spring_sale',
        },
        {
          'provider': 'custom',
          'provider_name': 'tiktok',
          'network': 'tiktok',
        },
      ]);
    },
  );

  test('attribution canonical fields and metadata keys validate', () async {
    expect(
      AppActor.instance.updateAttribution(
        const AppActorAttribution(
          provider: AppActorAttributionProvider.custom,
          providerName: ' facebook',
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.updateAttribution(
        AppActorAttribution(
          provider: AppActorAttributionProvider.custom,
          campaignName: 'x' * 1025,
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.updateAttribution(
        const AppActorAttribution(
          provider: AppActorAttributionProvider.custom,
          metadata: {'appactor.private': 'x'},
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.updateAttribution(
        const AppActorAttribution(
          provider: AppActorAttributionProvider.custom,
          metadata: {'integration.adjust_id': 'x'},
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(recordedCalls, isEmpty);
  });

  test('custom attribute keys reject reserved prefixes', () async {
    expect(
      AppActor.instance.setAttribute('', 'x'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute(r'$email', 'x'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute('appactor.source', 'x'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute('integration.adjust_id', 'x'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute('appVersion', 'x'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute('platform', 'x'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute('userCountry', 'x'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttributes({'AppActor.source': 'x'}),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute('x' * 65, 'x'),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute('bad key', 'x'),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('attribute values reject backend-incompatible shapes', () async {
    expect(
      AppActor.instance.setAttribute('score', double.nan),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttributes({
        'nested': {'value': true},
      }),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      AppActor.instance.setAttribute('mixed_array', ['a', 1]),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('enum fromString helpers parse wire values', () {
    expect(
      AppActorIntegrationIdentifier.fromString('appsflyer_id'),
      AppActorIntegrationIdentifier.appsFlyerId,
    );
    expect(
      AppActorAttributionProvider.fromString('apple_search_ads'),
      AppActorAttributionProvider.appleSearchAds,
    );
    expect(
      AppActorAttributionStatus.fromString('non_organic'),
      AppActorAttributionStatus.nonOrganic,
    );
  });
}
