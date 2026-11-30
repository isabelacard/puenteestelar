enum BadgeFilter { all, earned, locked }

class StarBadge {
  const StarBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.assetPath,
    required this.earned,
  });

  final String id;
  final String title;
  final String description;
  final String assetPath;
  final bool earned;
}
