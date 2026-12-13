const clickKeys = ['ttclid', 'gclid', 'gbraid', 'wbraid', 'fbclid'];
const _utms = [
  'utm_source',
  'utm_medium',
  'utm_campaign',
  'utm_term',
  'utm_content',
  'utm_id',
];

/// Decode fields separately so malformed values do not discard a valid campaign.
Map<String, String> parseAttributionUrl(String url) {
  if (url.length > 8192 ||
      !RegExp(r'^[A-Za-z][A-Za-z0-9+.-]*:').hasMatch(url)) {
    return {};
  }
  final link = url.split('#').first;
  final start = link.indexOf('?');
  if (start < 0) return {};
  final fields = <String, String>{};
  for (final pair in link.substring(start + 1).split('&')) {
    final separator = pair.indexOf('=');
    if (separator < 1) continue;
    final key = pair.substring(0, separator);
    final click = clickKeys.contains(key);
    if (fields.containsKey(key) || (!click && !_utms.contains(key))) continue;
    final String decoded;
    try {
      // Dart's query decoder requires ASCII input. Encode only raw non-ASCII
      // runs so existing percent escapes and form-style '+' are decoded once.
      final raw = pair.substring(separator + 1);
      if (raw.runes.any((r) => r >= 0xd800 && r <= 0xdfff)) continue;
      final encoded = raw.replaceAllMapped(
        RegExp(r'[^\x00-\x7f]+'),
        (match) => Uri.encodeComponent(match[0]!),
      );
      decoded = Uri.decodeQueryComponent(encoded);
    } on FormatException {
      continue;
    } on ArgumentError {
      continue;
    }
    if (RegExp(r'[\x00-\x1f\x7f-\x9f\u200b\ufeff\ufffd]').hasMatch(decoded)) {
      continue;
    }
    final value = decoded.trim();
    final limit = switch (key) {
      'utm_source' => 64,
      'utm_id' => 120,
      _ => 255,
    };
    if (value.isEmpty ||
        value.length > limit ||
        (click && RegExp(r'[^A-Za-z0-9._~-]').hasMatch(value))) {
      continue;
    }
    fields[key] = value;
  }
  return fields;
}
