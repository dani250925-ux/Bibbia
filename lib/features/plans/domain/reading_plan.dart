class ReadingPlan {
  const ReadingPlan({
    required this.id,
    required this.title,
    required this.description,
    required this.durationDays,
    required this.dayCount,
  });

  final String id;
  final String title;
  final String description;
  final int durationDays;
  final int dayCount;

  factory ReadingPlan.fromMap(String id, Map<String, Object?> data) {
    final durationDays = (data['durationDays'] as num?)?.toInt() ?? 7;
    final dayCount = (data['dayCount'] as num?)?.toInt() ?? durationDays;
    return ReadingPlan(
      id: id,
      title: data['title'] as String? ?? id,
      description: data['description'] as String? ?? '',
      durationDays: durationDays < 1 ? 1 : durationDays,
      dayCount: dayCount < 1 ? 1 : dayCount,
    );
  }
}
