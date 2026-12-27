import 'package:hive_flutter/hive_flutter.dart';
import '../models/user_model.dart';

/// Profiles created before the shop keep the original daily reward keys.
String playerKey(String field) {
  final id =
      Hive.isBoxOpen('userBox')
          ? Hive.box<UserModel>('userBox').get('currentUser')?.playerId
          : null;
  return id == null ? field : 'player.$id.$field';
}
