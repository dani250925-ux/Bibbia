class BibleTranslation {
  const BibleTranslation({
    required this.id,
    required this.name,
    required this.position,
  });

  final String id;
  final String name;
  final int position;

  factory BibleTranslation.fromMap(String id, Map<String, Object?> data) {
    return BibleTranslation(
      id: id,
      name: data['name'] as String? ?? id,
      position: (data['position'] as num?)?.toInt() ?? 0,
    );
  }
}
