import 'package:json_annotation/json_annotation.dart';

part 'skill.g.dart';

/// Skill portofolio yang disinkronkan dengan `SkillSerializer` di backend
/// Django (`/api/v1/skills/`, Tugas 6).
@JsonSerializable(fieldRename: FieldRename.snake)
class Skill {
  const Skill({
    required this.name,
    this.category = 'hard',
    this.level = 2,
    this.logo = '',
    this.description = '',
    this.id,
    this.categoryDisplay = '',
    this.levelDisplay = '',
    this.starCount = 0,
    this.isStarred = false,
  });

  factory Skill.fromJson(Map<String, dynamic> json) => _$SkillFromJson(json);

  /// Pilihan `Skill.CATEGORY_CHOICES` di Django.
  static const Map<String, String> categories = {
    'hard': 'Hard Skill',
    'soft': 'Soft Skill',
  };

  /// Pilihan `Skill.LEVEL_CHOICES` di Django.
  static const Map<int, String> levels = {
    1: 'Beginner',
    2: 'Intermediate',
    3: 'Advanced',
    4: 'Expert',
  };

  /// Primary key integer dari Django; tidak dikirim saat POST.
  @JsonKey(includeToJson: false)
  final int? id;

  final String name;

  @JsonKey(defaultValue: 'hard')
  final String category;

  @JsonKey(defaultValue: 2)
  final int level;

  /// URL logo; selalu kosong untuk soft skill.
  @JsonKey(defaultValue: '')
  final String logo;

  @JsonKey(defaultValue: '')
  final String description;

  // Field turunan yang dihitung server (read-only).
  @JsonKey(includeToJson: false, defaultValue: '')
  final String categoryDisplay;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String levelDisplay;

  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;

  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isStarred;

  /// Label kategori; memakai label lokal jika server tidak mengirimkannya.
  String get categoryLabel => categoryDisplay.isNotEmpty
      ? categoryDisplay
      : categories[category] ?? category;

  /// Label level; memakai label lokal jika server tidak mengirimkannya.
  String get levelLabel =>
      levelDisplay.isNotEmpty ? levelDisplay : levels[level] ?? '$level';

  Map<String, dynamic> toJson() => _$SkillToJson(this);
}
