import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';

class DentistRemindersScreen extends StatefulWidget {
  const DentistRemindersScreen({super.key});

  @override
  State<DentistRemindersScreen> createState() => _DentistRemindersScreenState();
}

class _DentistRemindersScreenState extends State<DentistRemindersScreen> {
  static const String _remindersBox = 'dentistRemindersBox';
  List<Map<String, dynamic>> _reminders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }

  void _loadReminders() async {
    final box = await Hive.openBox(_remindersBox);
    final stored = box.get('reminders');
    if (stored != null) {
      _reminders = List<Map<String, dynamic>>.from(
        (stored as List).map((e) => Map<String, dynamic>.from(e)),
      );
    } else {
      // Default reminder
      _reminders = [
        {
          'id': '1',
          'title': 'Regular Checkup',
          'date': DateTime.now().add(const Duration(days: 90)).toIso8601String(),
          'notes': 'Routine dental examination',
          'completed': false,
        },
      ];
      await box.put('reminders', _reminders);
    }
    setState(() => _isLoading = false);
  }

  void _saveReminders() async {
    final box = await Hive.openBox(_remindersBox);
    await box.put('reminders', _reminders);
  }

  void _addReminder() {
    final titleController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 90));

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          decoration: BoxDecoration(
            color: kMainBackgroundBlueDark,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localization.t('add_reminder'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: titleController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Title (e.g., Dental Checkup)',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Notes (optional)',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    builder: (context, child) => Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: ColorScheme.light(
                          primary: kMainLoadingIndicatorYellowdark,
                        ),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) {
                    setModalState(() => selectedDate = picked);
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today, color: Colors.white.withValues(alpha: 0.7)),
                      const SizedBox(width: 12),
                      Text(
                        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: () {
                    if (titleController.text.isNotEmpty) {
                      setState(() {
                        _reminders.add({
                          'id': DateTime.now().millisecondsSinceEpoch.toString(),
                          'title': titleController.text,
                          'date': selectedDate.toIso8601String(),
                          'notes': notesController.text,
                          'completed': false,
                        });
                      });
                      _saveReminders();
                      Navigator.pop(ctx);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          kMainLoadingIndicatorYellowdark,
                          kMainLoadingIndicatorYellowdark.withValues(alpha: 0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      localization.t('add_reminder'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleComplete(String id) {
    setState(() {
      final index = _reminders.indexWhere((r) => r['id'] == id);
      if (index != -1) {
        _reminders[index]['completed'] = !_reminders[index]['completed'];
      }
    });
    _saveReminders();
  }

  void _deleteReminder(String id) {
    setState(() {
      _reminders.removeWhere((r) => r['id'] == id);
    });
    _saveReminders();
  }

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
              kMainBackgroundBlueDark,
            ],
            radius: 1.2,
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.05,
                    vertical: sh * 0.02,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      _buildHeader(sw, sh),
                      SizedBox(height: sh * 0.03),

                      // Next Appointment
                      _buildNextAppointment(sw, sh),
                      SizedBox(height: sh * 0.03),

                      // All Reminders
                      _buildRemindersList(sw, sh),
                    ],
                  ),
                ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addReminder,
        backgroundColor: kMainLoadingIndicatorYellowdark,
        child: const Icon(Icons.add, color: Colors.black),
      ),
    );
  }

  Widget _buildHeader(double sw, double sh) {
    return AnimateOnOpen(
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: EdgeInsets.all(sw * 0.02),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: sw * 0.06,
              ),
            ),
          ),
          SizedBox(width: sw * 0.04),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localization.t('dentist_reminders'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.06,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  localization.t('never_miss'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: sw * 0.035,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextAppointment(double sw, double sh) {
    final upcoming = _reminders
        .where((r) =>
            !r['completed'] &&
            DateTime.parse(r['date']).isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) =>
          DateTime.parse(a['date']).compareTo(DateTime.parse(b['date'])));

    if (upcoming.isEmpty) {
      return AnimateOnOpen(
        delay: const Duration(milliseconds: 200),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(sw * 0.05),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Column(
            children: [
              Icon(
                Icons.event_available_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: sw * 0.12,
              ),
              SizedBox(height: sh * 0.02),
              Text(
                localization.t('no_upcoming'),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: sw * 0.04,
                ),
              ),
              SizedBox(height: sh * 0.01),
              Text(
                'Add a reminder to stay on track',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: sw * 0.03,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final next = upcoming.first;
    final nextDate = DateTime.parse(next['date']);
    final daysUntil = nextDate.difference(DateTime.now()).inDays;

    return AnimateOnOpen(
      delay: const Duration(milliseconds: 200),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(sw * 0.05),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.teal.withValues(alpha: 0.3),
              Colors.teal.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.teal, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.event_rounded, color: Colors.tealAccent, size: sw * 0.06),
                SizedBox(width: sw * 0.03),
                Text(
                  localization.t('next_appointment'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: sw * 0.04,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: sh * 0.02),
            Text(
              next['title'],
              style: TextStyle(
                color: Colors.white,
                fontSize: sw * 0.05,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: sh * 0.01),
            Text(
              '${nextDate.day}/${nextDate.month}/${nextDate.year} • In $daysUntil days',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: sw * 0.035,
              ),
            ),
            if (next['notes'].toString().isNotEmpty) ...[
              SizedBox(height: sh * 0.01),
              Text(
                next['notes'],
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: sw * 0.03,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRemindersList(double sw, double sh) {
    return AnimateOnOpen(
      delay: const Duration(milliseconds: 400),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localization.t('all_reminders'),
            style: TextStyle(
              color: Colors.white,
              fontSize: sw * 0.045,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: sh * 0.015),
          if (_reminders.isEmpty)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(sw * 0.06),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'No reminders yet. Tap + to add one.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: sw * 0.035,
                ),
              ),
            )
          else
            ..._reminders.map((reminder) => _buildReminderCard(sw, sh, reminder)),
        ],
      ),
    );
  }

  Widget _buildReminderCard(double sw, double sh, Map<String, dynamic> reminder) {
    final date = DateTime.parse(reminder['date']);
    final isCompleted = reminder['completed'];
    final isPast = date.isBefore(DateTime.now());

    return Dismissible(
      key: Key(reminder['id']),
      onDismissed: (_) => _deleteReminder(reminder['id']),
      background: Container(
        margin: EdgeInsets.only(bottom: sw * 0.025),
        padding: EdgeInsets.all(sw * 0.04),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        child: Icon(Icons.delete, color: Colors.red),
      ),
      child: GestureDetector(
        onTap: () => _toggleComplete(reminder['id']),
        child: Container(
          margin: EdgeInsets.only(bottom: sw * 0.025),
          padding: EdgeInsets.all(sw * 0.04),
          decoration: BoxDecoration(
            color: isCompleted
                ? Colors.green.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isCompleted
                  ? Colors.green.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? Colors.green.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isCompleted ? Icons.check_circle : Icons.event_rounded,
                  color: isCompleted ? Colors.green : Colors.white.withValues(alpha: 0.6),
                  size: 22,
                ),
              ),
              SizedBox(width: sw * 0.035),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder['title'],
                      style: TextStyle(
                        color: isCompleted
                            ? Colors.white.withValues(alpha: 0.5)
                            : Colors.white,
                        fontSize: sw * 0.04,
                        fontWeight: FontWeight.w600,
                        decoration: isCompleted ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    SizedBox(height: sh * 0.005),
                    Text(
                      '${date.day}/${date.month}/${date.year}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: sw * 0.03,
                      ),
                    ),
                  ],
                ),
              ),
              if (isPast && !isCompleted)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: sw * 0.02,
                    vertical: sh * 0.005,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    localization.t('overdue'),
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: sw * 0.025,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
