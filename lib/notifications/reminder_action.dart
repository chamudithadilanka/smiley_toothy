import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/utils/app_utils.dart';
import '../models/schedule_model.dart';

/// Keep the appointment ID or the original calendar date across a cold start.
/// No titles, patient notes or translated strings are needed to resolve a tap.
class ReminderAction {
  const ReminderAction.brush(this.dateKey, this.session, {this.edit = false})
    : visitId = null;
  const ReminderAction.visit(this.visitId, {this.edit = false})
    : dateKey = null,
      session = null;

  static const reschedule = 'reschedule';
  static const view = 'view_app';
  static const category = 'smiley_reminder';
  static final pending = ValueNotifier<ReminderAction?>(null);

  final String? dateKey, session, visitId;
  int? get customKey =>
      session?.startsWith('custom-') == true
          ? int.tryParse(session!.substring(7))
          : null;
  bool matches(ScheduleModel slot) =>
      dateKey == slot.dateKey &&
      (customKey == null ? session == slot.title : slot.key == customKey);
  final bool edit;
  String get payload =>
      visitId == null ? 'brush:$dateKey:$session' : 'visit:$visitId';
  String get historyId => 'routine_${session!.toLowerCase()}_$dateKey';

  static void receive(NotificationResponse response) {
    final action = parse(
      response.payload,
      edit: response.actionId == reschedule,
    );
    if (action != null) pending.value = action;
  }

  static ReminderAction? parse(String? payload, {bool edit = false}) {
    if (payload == null) return null;
    final parts = payload.split(':');
    if (parts.length == 2 && parts.first == 'visit' && parts.last.isNotEmpty) {
      return ReminderAction.visit(parts.last, edit: edit);
    }
    if (parts.length != 3 ||
        parts.first != 'brush' ||
        !(const ['Morning', 'Night'].contains(parts.last) ||
            RegExp(r'^custom-[0-9]{1,9}$').hasMatch(parts.last))) {
      return null;
    }
    final date = DateTime.tryParse(parts[1]);
    if (date == null || AppUtils.dateKey(date) != parts[1]) return null;
    return ReminderAction.brush(parts[1], parts.last, edit: edit);
  }

  static ReminderAction? fromHistory(String? id) {
    final match = RegExp(
      r'^(?:routine|reminder|completed|missed)_(morning|night)_(?:1h_|30m_)?(\d{4}-\d{2}-\d{2})$',
    ).firstMatch(id ?? '');
    if (match == null) return null;
    return parse(
      "brush:${match[2]}:${match[1] == 'morning' ? 'Morning' : 'Night'}",
    );
  }

  bool canEdit(ScheduleModel slot, DateTime now) {
    if (slot.isCompleted || !slot.isEnabled || !matches(slot)) {
      return false;
    }
    final day = slot.dateKey.compareTo(AppUtils.dateKey(now));
    if (day != 0) return day > 0;
    final end = session == 'Morning' ? 11 : 23;
    return now.hour < end || (now.hour == end && now.minute < 59);
  }
}
