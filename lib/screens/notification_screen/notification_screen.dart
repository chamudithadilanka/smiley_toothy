import 'package:flutter/material.dart';
import 'package:smiley_toothy/service/hive_service.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/l10n/localization_service.dart';
import 'package:smiley_toothy/notifications/notifications.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
import 'package:smiley_toothy/custom_widgets/premium_page_route.dart';
import 'package:smiley_toothy/screens/catch_up_screen/catch_up_screen.dart';

Future<void> notificationDialog(BuildContext context) {
  return showDialog(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (_) => const AnimateOnOpen(
      duration: Duration(milliseconds: 400),
      beginOffset: Offset(0, 0.15),
      child: NotificationDialogWidget(),
    ),
  );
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
    Notifications.cancelSpecificDeliveredNotification(item);
    setState(() {
      _notifications.removeWhere((e) =>
          e['id'] == item['id'] &&
          e['title'] == item['title'] &&
          e['date'] == item['date']);
    });
  }

  String _formatDateStr(String dateIso) {
    try {
      final date = DateTime.parse(dateIso);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final itemDate = DateTime(date.year, date.month, date.day);

      final hourStr = date.hour == 0
          ? '12'
          : date.hour > 12
              ? (date.hour - 12).toString().padLeft(2, '0')
              : date.hour.toString().padLeft(2, '0');
      final minStr = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';
      final timeStr = "$hourStr:$minStr $period";

      if (itemDate == today) {
        return "Today • $timeStr";
      } else if (itemDate == yesterday) {
        return "Yesterday • $timeStr";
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      child: Container(
        width: dialogWidth,
        height: dialogHeight,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              kMainBackgroundBlueNormal,
              kMainBackgroundBlueDark,
            ],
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
                  Row(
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
                  Row(
                    children: [
                      if (_notifications.isNotEmpty)
                        IconButton(
                          tooltip: 'Clear All',
                          onPressed: _clearAll,
                          icon: const Icon(
                            Icons.delete_sweep_rounded,
                            color: Colors.white70,
                            size: 26,
                          ),
                        ),
                      IconButton(
                        tooltip: 'Close',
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
                child: _isLoading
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
                              return AnimateOnOpen(
                                duration: const Duration(milliseconds: 400),
                                delay: Duration(milliseconds: index * 50),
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
          const Text(
            "All caught up! 🎉",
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

  // ── Helpers: resolve image asset + accent color from notification type ────
  _NotifStyle _resolveStyle(String title) {
    if (title.contains('Missed') || title.contains('missed')) {
      return _NotifStyle(
        asset: 'assets/image/sad.png',
        accentColor: const Color(0xFFFF5252),
        bgColor: const Color(0xFFFF5252),
        label: 'Missed',
      );
    } else if (title.contains('Completed') || title.contains('completed')) {
      return _NotifStyle(
        asset: 'assets/image/happy.png',
        accentColor: const Color(0xFF69FF47),
        bgColor: const Color(0xFF69FF47),
        label: 'Done',
      );
    } else if (title.contains('Reminder') || title.contains('reminder')) {
      return _NotifStyle(
        asset: 'assets/image/normal.png',
        accentColor: const Color(0xFF00E5FF),
        bgColor: const Color(0xFF00E5FF),
        label: 'Reminder',
      );
    } else {
      return _NotifStyle(
        asset: 'assets/image/crash.png',
        accentColor: kMianLoadingIndicatorYellowNormal,
        bgColor: kMianLoadingIndicatorYellowNormal,
        label: 'Alert',
      );
    }
  }

  Widget _buildNotificationCard(Map<String, dynamic> item) {
    final title = item['title']?.toString() ?? '';
    final body = item['body']?.toString() ?? '';
    final dateStr = item['date']?.toString() ?? '';
    final formattedDate = _formatDateStr(dateStr);
    final style = _resolveStyle(title);
    final isMissed = title.contains('Missed') || title.contains('missed');
    final isMorning = title.contains('Morning') || title.contains('morning');

    // Extract dateKey from the notification date
    String? notifDateKey;
    if (dateStr.isNotEmpty) {
      try {
        final dt = DateTime.parse(dateStr);
        notifDateKey =
            '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      } catch (_) {}
    }

    return GestureDetector(
      onTap: isMissed
          ? () {
              Navigator.pop(context);
              Navigator.push(
                context,
                PremiumPageRoute(
                  page: CatchUpScreen(
                    isMorning: isMorning,
                    dateKey: notifDateKey,
                  ),
                ),
              );
            }
          : null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.09),
              Colors.white.withValues(alpha: 0.03),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.07),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.09),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Colored left-accent bar ─────────────────────────────
                Container(
                  width: 4.5,
                  decoration: BoxDecoration(
                    color: style.accentColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                    ),
                  ),
                ),

                // ── Content ────────────────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ── Dynamic image avatar ──────────────────────
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: style.bgColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: style.accentColor.withValues(alpha: 0.4),
                              width: 1.8,
                            ),
                          ),
                          child: ClipOval(
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: Image.asset(
                                style.asset,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        // ── Text column ───────────────────────────────
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Type badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: style.accentColor.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  style.label,
                                  style: TextStyle(
                                    color: style.accentColor,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                body,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.80),
                                  fontSize: 11.5,
                                  fontFamily: 'Poppins',
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 10,
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    formattedDate,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.4),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Simple data class to hold resolved notification visual style ───────────
class _NotifStyle {
  final String asset;
  final Color accentColor;
  final Color bgColor;
  final String label;
  const _NotifStyle({
    required this.asset,
    required this.accentColor,
    required this.bgColor,
    required this.label,
  });
}
