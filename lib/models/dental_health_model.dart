import 'package:hive/hive.dart';
part 'dental_health_model.g.dart';

@HiveType(typeId: 3)
class DentalHealthRecord extends HiveObject {
  @HiveField(0)
  late String dateKey;

  @HiveField(1)
  late bool morningBrushed;

  @HiveField(2)
  late bool nightBrushed;

  @HiveField(3)
  late int brushingDuration; // in seconds

  @HiveField(4)
  late bool flossed;

  @HiveField(5)
  late double healthScore; // 0.0 - 100.0

  @HiveField(6)
  late String riskLevel; // 'low', 'medium', 'high'

  @HiveField(7)
  late List<String> recommendations;

  DentalHealthRecord({
    required this.dateKey,
    this.morningBrushed = false,
    this.nightBrushed = false,
    this.brushingDuration = 0,
    this.flossed = false,
    this.healthScore = 50.0,
    this.riskLevel = 'medium',
    this.recommendations = const [],
  });
}

@HiveType(typeId: 4)
class DentalHealthProfile extends HiveObject {
  @HiveField(0)
  late double overallScore; // 0.0 - 100.0

  @HiveField(1)
  late int streakDays;

  @HiveField(2)
  late int totalBrushingDays;

  @HiveField(3)
  late double averageScore;

  @HiveField(4)
  late String riskLevel;

  @HiveField(5)
  late List<String> topRecommendations;

  @HiveField(6)
  late DateTime lastUpdated;

  @HiveField(7)
  late Map<String, double> categoryScores;

  DentalHealthProfile({
    this.overallScore = 50.0,
    this.streakDays = 0,
    this.totalBrushingDays = 0,
    this.averageScore = 50.0,
    this.riskLevel = 'medium',
    this.topRecommendations = const [],
    DateTime? lastUpdated,
    Map<String, double>? categoryScores,
  })  : lastUpdated = lastUpdated ?? DateTime.now(),
        categoryScores = categoryScores ?? {};
}
