import 'package:hive/hive.dart';

@HiveType(typeId: 10)
class NotificationModel extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  String body;

  @HiveField(2)
  DateTime date;

  NotificationModel({
    required this.title,
    required this.body,
    required this.date,
  });
}
