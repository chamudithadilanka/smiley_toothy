import 'package:hive_flutter/hive_flutter.dart';
import '../l10n/localization_service.dart';
import '../notifications/notifications.dart';

class DentistVisit {
  const DentistVisit({
    required this.id,
    required this.title,
    required this.date,
    this.notes = '',
    this.completed = false,
    this.minutesBefore = -1,
    this.scheduled = false,
  });
  final String id, title, notes;
  final DateTime date;
  final bool completed, scheduled;
  final int minutesBefore;
  DateTime get alertAt => date.subtract(Duration(minutes: minutesBefore));
  bool get wantsAlert => !completed && minutesBefore >= 0;

  DentistVisit update({bool? completed, bool? scheduled}) => DentistVisit(
    id: id,
    title: title,
    date: date,
    notes: notes,
    minutesBefore: minutesBefore,
    completed: completed ?? this.completed,
    scheduled: scheduled ?? this.scheduled,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'notes': notes,
    'date': date.toIso8601String(),
    'completed': completed,
    'minutesBefore': minutesBefore,
    'scheduled': scheduled,
  };

  static DentistVisit? from(Object? raw) {
    if (raw is! Map) return null;
    final date = DateTime.tryParse('${raw['date']}')?.toLocal();
    final title = raw['title'];
    if (date == null || title is! String || raw['id'] == null) return null;
    // The original screen inserted this demo on its first launch.
    if (raw['id'] == '1' &&
        title == 'Regular Checkup' &&
        raw['notes'] == 'Routine dental examination' &&
        raw['completed'] == false &&
        !raw.containsKey('minutesBefore')) {
      return null;
    }
    return DentistVisit(
      id: raw['id'].toString(),
      title: title,
      date: date,
      notes: raw['notes']?.toString() ?? '',
      completed: raw['completed'] == true,
      minutesBefore:
          const [-1, 0, 60, 1440].contains(raw['minutesBefore'])
              ? raw['minutesBefore'] as int
              : -1,
      scheduled: raw['scheduled'] == true,
    );
  }

  // Deterministic across app restarts, outside the brushing alert ID range.
  int get alertId {
    var value = 0;
    for (final unit in id.codeUnits) {
      value = (value * 31 + unit) & 0x3fffffff;
    }
    return 100000 + value;
  }
}

class DentistAppointments {
  const DentistAppointments({
    this.schedule = _schedule,
    this.cancel = Notifications.cancelAppointment,
  });
  final Future<bool> Function(DentistVisit) schedule;
  final Future<void> Function(int) cancel;

  static Future<bool> _schedule(
    DentistVisit visit,
  ) => Notifications.scheduleAppointment(
    id: visit.alertId,
    visitId: visit.id,
    when: visit.alertAt,
    title: localization.t('dentist_reminders'),
    body:
        '${localization.t('next_appointment')} · ${visit.date.day}/${visit.date.month}  ${visit.date.hour.toString().padLeft(2, '0')}:${visit.date.minute.toString().padLeft(2, '0')}',
  );

  static Future<Box> _box() => Hive.openBox('dentistRemindersBox');

  Future<List<DentistVisit>> load() async {
    final raw = (await _box()).get('reminders');
    if (raw is! List) return [];
    return raw.map(DentistVisit.from).whereType<DentistVisit>().toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Update existing alarms in place without changing the user's visit details.
  Future<void> refreshLanguage() async {
    final now = DateTime.now();
    for (final visit in await load()) {
      if (visit.wantsAlert && visit.scheduled && visit.alertAt.isAfter(now)) {
        await schedule(visit);
      }
    }
  }

  Future<void> _write(DentistVisit visit, {bool remove = false}) async {
    final box = await _box();
    final raw = box.get('reminders');
    final items = <dynamic>[
      if (raw is List)
        for (final item in raw)
          if (item is! Map || item['id'].toString() != visit.id) item,
      if (!remove) visit.toMap(),
    ];
    await box.put('reminders', items);
  }

  Future<void> delete(DentistVisit visit) async {
    if (visit.scheduled) await cancel(visit.alertId);
    await _write(visit, remove: true);
  }

  /// Save the appointment even when notification access is unavailable.
  Future<bool> save(DentistVisit visit) async {
    final visits = await load();
    for (final old in visits) {
      if (old.id == visit.id && old.scheduled) await cancel(old.alertId);
    }
    await _write(visit.update(scheduled: false));
    if (!visit.wantsAlert) return true;
    if (!visit.alertAt.isAfter(DateTime.now()) ||
        visits.any(
          (v) => v.id != visit.id && v.scheduled && v.alertId == visit.alertId,
        )) {
      return false;
    }
    try {
      if (!await schedule(visit)) return false;
    } catch (_) {
      return false;
    }
    try {
      await _write(visit.update(scheduled: true));
    } catch (_) {
      await cancel(visit.alertId);
      rethrow;
    }
    return true;
  }
}
