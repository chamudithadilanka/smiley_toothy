import 'health_ui.dart';
import 'package:flutter/material.dart';
import '../../l10n/localization_service.dart';
import '../../service/dentist_appointments.dart';

const _alerts = {
  -1: 'no_alert',
  0: 'at_visit',
  60: 'hour_before',
  1440: 'day_before',
};
String _dateTime(BuildContext context, DateTime date) =>
    '${shortDate(date)}  ·  ${TimeOfDay.fromDateTime(date).format(context)}';

class DentistRemindersScreen extends StatefulWidget {
  const DentistRemindersScreen({
    super.key,
    this.store = const DentistAppointments(),
    this.editVisitId,
  });
  final DentistAppointments store;
  final String? editVisitId;
  @override
  State<DentistRemindersScreen> createState() => _DentistRemindersScreenState();
}

class _DentistRemindersScreenState extends State<DentistRemindersScreen> {
  List<DentistVisit> visits = [];
  bool busy = true, failed = false;
  bool _handledAlert = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      visits = await widget.store.load();
      failed = false;
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() => busy = false);
    final id = widget.editVisitId;
    if (id != null && !failed && !_handledAlert) {
      _handledAlert = true;
      final visit = visits.where((v) => v.id == id && !v.completed).firstOrNull;
      if (visit != null) {
        await _edit(visit);
      } else {
        message(context, 'alert_expired');
      }
    }
  }

  Future<void> _commit(DentistVisit visit, {bool delete = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (delete) {
        await widget.store.delete(visit);
      } else {
        final success = await widget.store.save(visit);
        if (!success && mounted) message(context, 'alert_failed');
      }
    } catch (_) {
      if (mounted) message(context, 'health_save_error');
    }
    await _load();
  }

  Future<void> _edit([DentistVisit? visit]) async {
    final updated = await showModalBottomSheet<DentistVisit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) => _VisitForm(visit),
    );
    if (updated != null && mounted) await _commit(updated);
  }

  Future<void> _delete(DentistVisit visit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(context.tr('delete_visit')),
            content: Text(visit.title),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(context.tr('delete')),
              ),
            ],
          ),
    );
    if (confirmed == true && mounted) await _commit(visit, delete: true);
  }

  @override
  Widget build(BuildContext context) => HealthPage(
    title: 'dentist_reminders',
    refreshMinutes: true,
    content: (context) {
      if (failed) {
        return [
          Panel(
            child: TextButton(
              onPressed: _load,
              child: Text(context.tr('health_retry')),
            ),
          ),
        ];
      }
      final now = DateTime.now();
      final upcoming = visits.where((v) => !v.completed && v.date.isAfter(now));
      final next = upcoming.firstOrNull;
      return [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.event_available_rounded, color: blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(context.tr('next_appointment'), style: heading),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (next != null) ...[
                Text(next.title, style: tileTitle),
                Text(
                  _dateTime(context, next.date),
                  style: detail.copyWith(color: blue),
                ),
              ] else
                Text(context.tr('no_upcoming'), style: detail),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: blue,
                  minimumSize: const Size(0, 48),
                ),
                onPressed: busy ? null : () => _edit(),
                icon: const Icon(Icons.add_rounded),
                label: Text(context.tr('add_reminder')),
              ),
              if (busy) const LinearProgressIndicator(),
            ],
          ),
        ),
        if (visits.isNotEmpty)
          Text(context.tr('all_reminders'), style: heading),
        for (final visit in [
          ...upcoming,
          ...visits.reversed.where((v) => !v.completed && !v.date.isAfter(now)),
          ...visits.reversed.where((v) => v.completed),
        ])
          _card(context, visit, now),
      ];
    },
  );

  Widget _card(BuildContext context, DentistVisit v, DateTime now) {
    final overdue = !v.completed && !v.date.isAfter(now);
    final color =
        v.completed
            ? mint
            : overdue
            ? amber
            : blue;
    return Panel(
      key: ValueKey(v.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(v.title, style: heading),
          const SizedBox(height: 5),
          Text(
            _dateTime(context, v.date),
            style: tileTitle.copyWith(color: color),
          ),
          if (v.notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(v.notes, style: detail),
            ),
          if (!v.completed) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  v.scheduled
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color: color,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr(
                      overdue
                          ? 'overdue'
                          : v.scheduled
                          ? _alerts[v.minutesBefore]!
                          : v.wantsAlert
                          ? 'alert_off'
                          : 'no_alert',
                    ),
                    style: detail,
                  ),
                ),
              ],
            ),
          ],
          const Divider(color: Color(0xFFE5EBF6)),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed:
                      busy
                          ? null
                          : () => _commit(v.update(completed: !v.completed)),
                  icon: Icon(
                    v.completed
                        ? Icons.undo_rounded
                        : Icons.check_circle_outline_rounded,
                  ),
                  label: Text(context.tr(v.completed ? 'undo_visit' : 'done')),
                ),
              ),
              if (!v.completed)
                IconButton(
                  tooltip: context.tr('edit_visit'),
                  onPressed: busy ? null : () => _edit(v),
                  icon: const Icon(Icons.edit_outlined, color: blue),
                ),
              IconButton(
                tooltip: context.tr('delete'),
                onPressed: busy ? null : () => _delete(v),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VisitForm extends StatefulWidget {
  const _VisitForm(this.visit);
  final DentistVisit? visit;
  @override
  State<_VisitForm> createState() => _VisitFormState();
}

class _VisitFormState extends State<_VisitForm> {
  final form = GlobalKey<FormState>();
  late String title = widget.visit?.title ?? '';
  late String notes = widget.visit?.notes ?? '';
  late int lead = widget.visit?.minutesBefore ?? 60;
  late DateTime date =
      widget.visit?.date ??
      DateUtils.dateOnly(
        DateTime.now().add(const Duration(days: 1)),
      ).add(const Duration(hours: 9));
  bool invalid = false;

  Future<void> _date() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: date.isBefore(now) ? now : date,
      firstDate: now,
      lastDate: DateTime(now.year + 10, 12, 31),
    );
    if (picked != null && mounted) {
      setState(
        () =>
            date = DateTime(
              picked.year,
              picked.month,
              picked.day,
              date.hour,
              date.minute,
            ),
      );
    }
  }

  Future<void> _time() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(date),
    );
    if (picked != null && mounted) {
      setState(
        () =>
            date = DateTime(
              date.year,
              date.month,
              date.day,
              picked.hour,
              picked.minute,
            ),
      );
    }
  }

  void _save() {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    final visit = DentistVisit(
      id: widget.visit?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: title.trim(),
      notes: notes.trim(),
      date: date,
      minutesBefore: lead,
    );
    if (!date.isAfter(DateTime.now()) ||
        (visit.wantsAlert && !visit.alertAt.isAfter(DateTime.now()))) {
      setState(() => invalid = true);
      return;
    }
    Navigator.pop(context, visit);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        22,
        20,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.tr(widget.visit == null ? 'add_reminder' : 'edit_visit'),
              style: heading,
            ),
            const SizedBox(height: 18),
            TextFormField(
              initialValue: title,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: context.tr('visit_title'),
                border: const OutlineInputBorder(),
              ),
              validator:
                  (v) =>
                      v == null || v.trim().isEmpty
                          ? context.tr('title_required')
                          : null,
              onSaved: (v) => title = v!,
            ),
            TextFormField(
              initialValue: notes,
              maxLength: 300,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: context.tr('visit_notes'),
                border: const OutlineInputBorder(),
              ),
              onSaved: (v) => notes = v!,
            ),
            Wrap(
              spacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: _date,
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text(shortDate(date)),
                ),
                OutlinedButton.icon(
                  onPressed: _time,
                  icon: const Icon(Icons.schedule_rounded),
                  label: Text(TimeOfDay.fromDateTime(date).format(context)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: lead,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: context.tr('visit_alert'),
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final e in _alerts.entries)
                  DropdownMenuItem(
                    value: e.key,
                    child: Text(context.tr(e.value)),
                  ),
              ],
              onChanged: (v) => setState(() => lead = v!),
            ),
            if (invalid)
              Text(
                context.tr('future_time'),
                style: const TextStyle(color: Colors.red),
              ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: blue,
                minimumSize: const Size(0, 48),
              ),
              child: Text(context.tr('save')),
            ),
          ],
        ),
      ),
    ),
  );
}
