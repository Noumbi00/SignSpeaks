import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_constants.dart';

/// Optional online rewrite — **never** throws; returns `null` on any failure.
///
/// Expected response body (strict JSON): `{"optimized_text":"..."}`.
///
/// Auth (MVP): `Authorization: Bearer <apiKey>`. If your backend uses a
/// different scheme, change headers in one place here.
class NlpOnlineService {
  Future<String?> optimize({
    required String text,
    required String locale,
    required String baseUrl,
    required String apiKey,
  }) async {
    final trimmedUrl = baseUrl.trim();
    if (trimmedUrl.isEmpty || apiKey.trim().isEmpty) return null;

    Uri uri;
    try {
      uri = Uri.parse(trimmedUrl);
    } catch (_) {
      return null;
    }

    final body = jsonEncode({'text': text, 'locale': locale});

    try {
      final resp = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              'Accept': 'application/json',
              'Authorization': 'Bearer ${apiKey.trim()}',
            },
            body: body,
          )
          .timeout(NlpConstants.onlineTimeout);

      if (resp.statusCode < 200 || resp.statusCode >= 300) return null;

      final decoded = jsonDecode(resp.body);
      if (decoded is! Map<String, dynamic>) return null;
      final opt = decoded['optimized_text'];
      if (opt is! String) return null;
      final out = opt.trim();
      return out.isEmpty ? null : out;
    } on Object {
      return null;
    }
  }
}
