enum BadgeFilter { all, earned, locked }

class StarBadge {
  const StarBadge({
    required this.id,
    required this.title,
    required this.category,
    required this.condition,
    required this.description,
    required this.assetPath,
    required this.earned,
    required this.progress,
    required this.target,
    required this.progressUnit,
    this.unlockedAt,
  });

  final String id;
  final String title;
  final String category;
  final String condition;
  final String description;
  final String assetPath;
  final bool earned;
  final int progress;
  final int target;
  final String progressUnit;
  final String? unlockedAt;
}
