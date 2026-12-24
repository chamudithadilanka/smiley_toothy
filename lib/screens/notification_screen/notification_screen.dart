import 'package:flutter/material.dart';
import '../../notifications/reminder_action.dart';
import '../../notifications/reminder_navigation.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/screens/catch_up_screen/catch_up_screen.dart';

Future<void> notificationDialog(BuildContext context) async {
  final result = await showDialog<ReminderAction>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder:
        (_) =>
            MediaQuery.disableAnimationsOf(context)
                ? const NotificationDialogWidget()
                : const AnimateOnOpen(
                  duration: Duration(milliseconds: 400),
                  beginOffset: Offset(0, 0.15),
                  child: NotificationDialogWidget(),
                ),
  );
  if (result == null || !context.mounted) return;
  await openReminder(context, result);
}

class NotificationDialogWidget extends StatefulWidget {
  const NotificationDialogWidget({super.key});

  @override
  State<NotificationDialogWidget> createState() =>
      _NotificationDialogWidgetState();
}

class _NotificationDialogWidgetState extends State<NotificationDialogWidget> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAndSync();
  }

  Future<void> _loadAndSync() async {
    // 1. Sync past notifications asynchronously
    await Notifications.syncPastNotifications();
    if (!mounted) return;

    // 2. Fetch and sort notifications
    HivService.markNotificationsSeen();
    _refreshNotifications();
  }

  void _refreshNotifications() {
    final list = HivService.getNotifications();
    list.sort((a, b) {
      final aDateStr = a['date']?.toString() ?? '';
      final bDateStr = b['date']?.toString() ?? '';
      final aDate =
          DateTime.tryParse(aDateStr) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate =
          DateTime.tryParse(bDateStr) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    if (mounted) {
      setState(() {
        _notifications = list;
        _isLoading = false;
      });
    }
  }

  void _clearAll() {
    HivService.clearNotifications();
    Notifications.clearDeliveredNotifications();
    setState(() {
      _notifications = [];
    });
  }

  void _deleteSingle(Map<String, dynamic> item) {
    HivService.deleteNotification(item);
    final id = item['id']?.toString();
    if (id != null) Notifications.clearDeliveredNotifications(historyId: id);
    setState(() {
      _notifications.removeWhere(
        (e) =>
            e['id'] == item['id'] &&
            e['title'] == item['title'] &&
            e['date'] == item['date'],
      );
    });
  }

  String _formatDateStr(String dateIso) {
    try {
      final date = DateTime.parse(dateIso);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final itemDate = DateTime(date.year, date.month, date.day);

      final hourStr =
          date.hour == 0
              ? '12'
              : date.hour > 12
              ? (date.hour - 12).toString().padLeft(2, '0')
              : date.hour.toString().padLeft(2, '0');
      final minStr = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';
      final timeStr = localization.time("$hourStr:$minStr $period");

      if (itemDate == today) {
        return "${localization.t('today_label')} • $timeStr";
      } else if (itemDate == yesterday) {
        return "${localization.t('yesterday_label')} • $timeStr";
      } else {
        return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} • $timeStr";
      }
    } catch (_) {
      return dateIso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final dialogHeight = (size.height * 0.65).clamp(420.0, 560.0);
    final dialogWidth = (size.width * 0.95).clamp(320.0, 390.0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Container(
        width: dialogWidth,
        height: dialogHeight,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [kMainBackgroundBlueNormal, kMainBackgroundBlueDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: kMianLoadingIndicatorYellowNormal
                                  .withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.notifications_active_outlined,
                              color: kMianLoadingIndicatorYellowNormal,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            localization.t('notifications'),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      if (_notifications.isNotEmpty)
                        IconButton(
                          tooltip: context.tr('clear_alerts'),
                          onPressed: _clearAll,
                          icon: const Icon(
                            Icons.delete_sweep_rounded,
                            color: Colors.white70,
                            size: 26,
                          ),
                        ),
                      IconButton(
                        tooltip:
                            MaterialLocalizations.of(
                              context,
                            ).closeButtonTooltip,
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white70,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1, thickness: 1.2),

            // ── Body ──
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child:
                    _isLoading
                        ? Center(
                          key: const ValueKey('loading'),
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              kMianLoadingIndicatorYellowNormal,
                            ),
                          ),
                        )
                        : _notifications.isEmpty
                        ? _buildEmptyState(key: const ValueKey('empty'))
                        : ListView.builder(
                          key: const ValueKey('list'),
                          physics: const BouncingScrollPhysics(),
                          itemCount: _notifications.length,
                          itemBuilder: (context, index) {
                            final item = _notifications[index];
                            if (MediaQuery.disableAnimationsOf(context)) {
                              return _buildDismissibleCard(item, index);
                            }
                            return AnimateOnOpen(
                              duration: const Duration(milliseconds: 400),
                              delay: Duration(
                                milliseconds: index.clamp(0, 4) * 50,
                              ),
                              beginOffset: const Offset(-0.05, 0.0),
                              child: _buildDismissibleCard(item, index),
                            );
                          },
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({required Key key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Lovely tooth image for empty state
          SizedBox(
            width: 100,
            height: 100,
            child: Image.asset(
              'assets/image/lovly_tooth.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            localization.t('caught_up'),
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            localization.t('no_notifications'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 14,
              fontFamily: 'Poppins',
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDismissibleCard(Map<String, dynamic> item, int index) {
    return Dismissible(
      key: ValueKey('${item['id']}_${item['date']}_$index'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _deleteSingle(item),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
          size: 28,
        ),
      ),
      child: _buildNotificationCard(item),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> item) {
    final action = ReminderAction.fromHistory(item['id']?.toString());
    final slot = action == null ? null : reminderSlot(action);
    final missed = item['status'] == 'missed' && slot?.isCompleted != true;
    final done = item['status'] == 'done' || slot?.isCompleted == true;
    final editable =
        slot != null && action != null && action.canEdit(slot, DateTime.now());
    final title =
        action == null
            ? item['title']?.toString() ?? ''
            : context.tr(
              action.session == 'Morning' ? 'morning_routine' : 'night_routine',
            );
    final label =
        done
            ? context.tr('done')
            : missed
            ? context.tr('brushing_missed')
            : slot != null
                ? "${context.tr('brush_alert')}  ·  ${localization.time(slot.time)}"
                : item['body']?.toString() ?? '';
    final color =
        done
            ? const Color(0xFF008568)
            : missed
            ? const Color(0xFFC44C35)
            : kMainBackgroundBlueDark;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap:
                missed && action != null && slot != null
                    ? () {
                      final nav = Navigator.of(context);
                      nav.pop();
                      nav.push(
                        MaterialPageRoute<void>(
                          builder:
                              (_) => CatchUpScreen(
                                isMorning: action.session == 'Morning',
                                dateKey: action.dateKey,
                              ),
                        ),
                      );
                    }
                    : null,
            child: Row(
              children: [
                TweenAnimationBuilder<double>(
                  duration:
                      MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 750),
                  curve: Curves.easeOutBack,
                  tween: Tween(begin: .55, end: 1),
                  builder:
                      (_, v, child) => Transform.rotate(
                        angle: (v - 1) * .45,
                        child: Transform.scale(scale: v, child: child),
                      ),
                  child: CircleAvatar(
                    radius: 25,
                    backgroundColor: color.withValues(alpha: .1),
                    child: Image.asset(
                      'assets/image/${done
                          ? 'happy'
                          : missed
                          ? 'sad'
                          : 'normal'}.png',
                      width: 41,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Color(0xFF142E58),
                          fontSize: 15,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        label,
                        style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        _formatDateStr(item['date']?.toString() ?? ''),
                        style: const TextStyle(
                          color: Color(0xFF526785),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (slot != null && action != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              alignment: WrapAlignment.end,
              children: [
                if (editable)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: kMainBackgroundBlueDark,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed:
                        () => Navigator.pop(
                          context,
                          ReminderAction.brush(
                            action.dateKey,
                            action.session,
                            edit: true,
                          ),
                        ),
                    child: Text(context.tr('reschedule')),
                  ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: kMainBackgroundBlueDark,
                  ),
                  onPressed: () => Navigator.pop(context, action),
                  child: Text(context.tr('view_app')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
