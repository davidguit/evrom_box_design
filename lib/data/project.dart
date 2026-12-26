class Project {
  const Project({
    required this.id,
    required this.name,
    required this.width,
    required this.height,
    required this.depth,
    required this.updatedAt,
    this.isTemplate = false,
  });

  final String id, name;
  final double width, height, depth; // mm
  final DateTime updatedAt;
  final bool isTemplate;

  Project copyWith({String? id, String? name, bool? isTemplate}) => Project(
        id: id ?? this.id,
        name: name ?? this.name,
        width: width,
        height: height,
        depth: depth,
        updatedAt: DateTime.now(),
        isTemplate: isTemplate ?? this.isTemplate,
      );

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'w': width, 'h': height, 'd': depth,
        'at': updatedAt.toIso8601String(), 'tpl': isTemplate,
      };

  factory Project.fromJson(Map<String, dynamic> j) => Project(
        id: j['id'] as String,
        name: j['name'] as String,
        width: (j['w'] as num).toDouble(),
        height: (j['h'] as num).toDouble(),
        depth: (j['d'] as num).toDouble(),
        updatedAt: DateTime.parse(j['at'] as String),
        isTemplate: j['tpl'] as bool? ?? false,
      );
}
