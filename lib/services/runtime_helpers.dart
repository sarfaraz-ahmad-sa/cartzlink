import 'package:http/http.dart' as http;

String normalizeErpHost(String input) {
  var value = input.trim();
  if (value.isEmpty) return '';

  try {
    final candidate = value.contains('://') ? value : 'https://$value';
    final uri = Uri.parse(candidate);
    if (uri.host.isNotEmpty) return uri.host.toLowerCase();
  } catch (_) {}

  value = value.replaceFirst(RegExp(r'^https?://', caseSensitive: false), '');
  value = value.replaceFirst(RegExp(r'/.*$'), '');
  value = value.replaceFirst(RegExp(r'/+$'), '');
  return value.toLowerCase();
}

String normalizeLegacyUser(String? input) {
  var value = (input ?? '')
      .replaceAll(RegExp(r'[\u200B-\u200D\u2060\u00A0]'), '')
      .trim();
  const replacements = <String, String>{
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
  };
  for (final entry in replacements.entries) {
    value = value.replaceAll(entry.key, entry.value);
  }
  return value;
}

String ensureHttps(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '';
  if (RegExp(r'^https?://', caseSensitive: false).hasMatch(trimmed)) {
    return trimmed;
  }
  if (trimmed.startsWith('//')) return 'https:$trimmed';
  return 'https://$trimmed';
}

String originOrDefault(String value, {String fallback = ''}) {
  try {
    final trimmed = value.trim();
    final uri = Uri.parse(
      trimmed.contains('://') ? trimmed : ensureHttps(trimmed),
    );
    if (uri.host.isEmpty || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return fallback;
    }
    return Uri(
      scheme: uri.scheme.isEmpty ? 'https' : uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
    ).toString().replaceFirst(RegExp(r'/$'), '');
  } catch (_) {
    return fallback;
  }
}

String _runTags(String html) {
  final values = <String>[];
  final pattern = RegExp(
    r'''<script[^>]*>(.*?)</script>|window\.location(?:\.href)?\s*=\s*['"]([^'"]+)['"]''',
    caseSensitive: false,
    dotAll: true,
  );

  for (final match in pattern.allMatches(html)) {
    final script = match.group(1);
    if (script != null) {
      values.add(script);
    }
    final direct = match.group(2);
    if (direct != null) {
      values.add('window.location="$direct";');
    }
  }

  return values.join('\n');
}

Uri? _extractRedirectTarget(String html, Uri base) {
  final body = _runTags(html);
  for (final match in RegExp(
    r'''window\.location(?:\.href)?\s*=\s*['"]([^'"]+)['"]''',
    caseSensitive: false,
  ).allMatches(body)) {
    final raw = match.group(1)?.trim() ?? '';
    if (raw.isEmpty) continue;
    final target = Uri.tryParse(raw);
    final resolved = target == null ? null : base.resolveUri(target);
    if (resolved != null &&
        (resolved.scheme == 'http' || resolved.scheme == 'https')) {
      return resolved.removeFragment();
    }
  }
  return null;
}

Future<String?> _fetchViaHttp({
  required Uri url,
  required Duration timeout,
}) async {
  try {
    final response = await http
        .get(url, headers: probeHeaders)
        .timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    return response.body;
  } catch (_) {
    return null;
  }
}

const Map<String, String> probeHeaders = {
  'Accept': 'text/html,*/*',
  'User-Agent':
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36',
};

Future<String?> resolveOrigin(
  String value, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final host = normalizeErpHost(value);
  if (host.isEmpty) return null;

  final preferred = originOrDefault(value, fallback: 'https://$host');
  final sameSchemeAlt = preferred.startsWith('https://')
      ? 'http://$host'
      : 'https://$host';
  final candidates = <String>[preferred];
  if (sameSchemeAlt != preferred) candidates.add(sameSchemeAlt);

  for (final candidate in candidates) {
    final uri = Uri.parse(candidate);
    final body = await _fetchViaHttp(url: uri, timeout: timeout);
    if (body == null) continue;

    final hasMarkup = RegExp('<[a-z!]', caseSensitive: false).hasMatch(body);
    if (hasMarkup) return candidate;

    final target = _extractRedirectTarget(body, uri);
    if (target == null) continue;

    final redirected = await _fetchViaHttp(url: target, timeout: timeout);
    if (redirected != null &&
        RegExp('<[a-z!]', caseSensitive: false).hasMatch(redirected)) {
      final host2 = target.host;
      return target.scheme == 'https' ? 'https://$host2' : 'http://$host2';
    }
  }
  return null;
}

bool sameOrigin(String a, String b) {
  try {
    final ua = Uri.parse(a);
    final ub = Uri.parse(b);
    return ua.scheme == ub.scheme && ua.host == ub.host && ua.port == ub.port;
  } catch (_) {
    return false;
  }
}
