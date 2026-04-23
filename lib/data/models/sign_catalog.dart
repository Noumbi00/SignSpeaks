/// One row in [sign_catalog.json]: maps a logical [id] to pack-specific Lottie paths.
class SignCatalogEntry {
  SignCatalogEntry({
    required this.id,
    required this.aslAsset,
    required this.lsfAsset,
  });

  final String id;
  final String aslAsset;
  final String lsfAsset;

  /// Pick the asset path for the active sign pack (`asl` / `lsf`).
  String assetForPack(String pack) {
    final p = pack.toLowerCase();
    return p == 'lsf' ? lsfAsset : aslAsset;
  }
}

/// In-memory view of the sign catalog for fast lookups by [id].
class SignCatalog {
  SignCatalog._(this._byId);

  final Map<String, SignCatalogEntry> _byId;

  static SignCatalog? tryParse(Map<String, dynamic>? json) {
    if (json == null) return null;
    final signs = json['signs'];
    if (signs is! List) return null;
    final map = <String, SignCatalogEntry>{};
    for (final item in signs) {
      if (item is! Map<String, dynamic>) continue;
      final id = item['id'] as String?;
      final asl = item['aslAsset'] as String?;
      if (id == null || asl == null || asl.isEmpty) continue;
      final lsf = item['lsfAsset'] as String? ?? '';
      map[id] = SignCatalogEntry(id: id, aslAsset: asl, lsfAsset: lsf);
    }
    return SignCatalog._(map);
  }

  SignCatalogEntry? operator [](String id) => _byId[id];
}
