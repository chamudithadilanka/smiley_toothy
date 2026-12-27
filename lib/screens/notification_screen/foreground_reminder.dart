import 'dart:async';

import 'package:flutter/material.dart';

import '../../color_theme/profile_look.dart';
import '../../l10n/localization_service.dart';
import '../../notifications/notifications.dart';
import '../../notifications/reminder_action.dart';
import '../../notifications/reminder_navigation.dart';
import '../../service/hive_service.dart';

/// The system still owns the scheduled notification. This overlay neither
/// posts a second notification nor marks the ten-minute reminder as seen.
class ForegroundReminder {
  static const _headStart = Duration(seconds: 6);
  static const _lifetime = Duration(seconds: 15);

  Timer? _timer;
  OverlayEntry? _entry;
  StreamSubscription<dynamic>? _changes;
  VoidCallback? _stopInboxListener;
  (int, DateTime)? _shown;

  void hide() {
    _timer?.cancel();
    _timer = null;
    _changes?.cancel();
    _changes = null;
    _stopInboxListener?.call();
    _stopInboxListener = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  void check(
    BuildContext context,
    BrushReminder reminder,
    DateTime now,
    ProfileLook look,
  ) {
    final age = now.difference(reminder.at);
    final occurrence = (reminder.id, reminder.at);
    if (age.isNegative ||
        age >= _headStart + _lifetime ||
        _shown == occurrence) {
      return;
    }
    hide();
    final action = reminder.action;
    bool current() {
      final latest = BrushReminder.dueToday(now);
      return latest?.id == reminder.id && latest?.at == reminder.at;
    }

    void open(bool edit) {
      hide();
      if (!current()) return;
      ReminderAction.pending.value = ReminderAction.brush(
        action.dateKey,
        action.session,
        edit: edit,
      );
    }

    void show() {
      if (!context.mounted ||
          !current() ||
          ReminderAction.pending.value != null ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        hide();
        return;
      }
      final slot = reminderSlot(action);
      if (slot == null) {
        hide();
        return;
      }
      _shown = occurrence;
      _entry = OverlayEntry(
        builder:
            (_) => _Banner(
              reminder: reminder,
              look: look,
              onClose: hide,
              onView: () => open(false),
              onEdit: action.canEdit(slot, now) ? () => open(true) : null,
            ),
      );
      Overlay.of(context, rootOverlay: true).insert(_entry!);
      _timer = Timer(_lifetime, hide);
    }

    // A cleared inbox, completed brush, or reschedule can invalidate the
    // banner while the system notification is still on screen.
    void recheck() {
      if (!current()) hide();
    }

    _changes = HivService.scheduleBox.watch().listen((_) => recheck());
    final inbox = HivService.notificationChanges;
    inbox.addListener(recheck);
    // Hive iterates its live listener list when the inbox is cleared.
    _stopInboxListener =
        () => scheduleMicrotask(() => inbox.removeListener(recheck));
    _timer = Timer(_headStart - age, show);
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.reminder,
    required this.look,
    required this.onClose,
    required this.onView,
    required this.onEdit,
  });
  final BrushReminder reminder;
  final ProfileLook look;
  final VoidCallback onClose, onView;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final night = reminder.action.session == 'Night';
    final reduced = MediaQuery.disableAnimationsOf(context);
    final colors =
        look.pink
            ? [look.background.first, look.primary]
            : night
            ? const [Color(0xff31276e), Color(0xff5545ac)]
            : const [Color(0xff134abc), Color(0xff1268d6)];
    final card = Semantics(
      liveRegion: true,
      child: Material(
        elevation: 9,
        shadowColor: colors.first.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(colors: colors)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Image.asset(
                      night ? 'assets/image/moon.png' : 'assets/image/sun.png',
                      width: 48,
                      height: 48,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              night ? 'night_routine' : 'morning_routine',
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            reminder.body,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('dismiss'),
                      onPressed: onClose,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      if (onEdit != null)
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          onPressed: onEdit,
                          child: Text(context.tr('reschedule')),
                        ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: colors.first,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 9,
                          ),
                        ),
                        onPressed: onView,
                        child: Text(context.tr('open_routine')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child:
              reduced
                  ? card
                  : TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    builder:
                        (_, value, child) => FractionalTranslation(
                          translation: Offset(0, -.8 * (1 - value)),
                          child: Opacity(opacity: value, child: child),
                        ),
                    child: card,
                  ),
        ),
      ),
    );
  }
}
