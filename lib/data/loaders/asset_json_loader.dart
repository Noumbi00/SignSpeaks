import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Loads a JSON asset as a decoded [Map] (MVP: all our JSON files are objects).
///
/// Returns `null` if the file is missing or not a JSON object — callers decide UX.
Future<Map<String, dynamic>?> loadJsonObject(String assetPath) async {
  try {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    return null;
  } catch (_) {
    return null;
  }
}

/// Returns true if [assetPath] exists in the asset bundle (used before Lottie).
Future<bool> assetExists(String assetPath) async {
  try {
    await rootBundle.load(assetPath);
    return true;
  } catch (_) {
    return false;
  }
}
