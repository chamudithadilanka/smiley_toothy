import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../color_theme/profile_look.dart';
import '../../models/schedule_model.dart';
import '../../service/hive_service.dart';
import '../../service/tooth_care.dart';
import 'pet_room.dart';

Future<void> openToothWash(BuildContext context, ScheduleModel slot) async {
  if (!ToothCare.eligible(slot) || ModalRoute.of(context)?.isCurrent != true) {
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => ToothWashScreen(slot: slot),
    ),
  );
}

/// The timer and dashboard use the same Wash tab as a normal room visit.
class ToothWashScreen extends StatelessWidget {
  const ToothWashScreen({super.key, required this.slot});
  final ScheduleModel slot;

  @override
  Widget build(BuildContext context) => PetRoom(
    look: ProfileLook.from(
      Hive.isBoxOpen('userBox') ? HivService.getUser()?.gender : null,
    ),
    washSlot: slot,
  );
}
