import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../color_theme/profile_look.dart';
import '../../l10n/localization_service.dart';
import '../../notifications/notifications.dart';
import '../../notifications/reminder_action.dart';
import '../../notifications/reminder_navigation.dart';
import '../../service/hive_service.dart';
import '../calender_screen/widgets/brushing_scene.dart';
import '../home_screen/widgets/animated_tooth.dart';

extension _InboxPalette on ProfileLook {
  Color get surface => pink ? paper : routinePaper;
  Color get ink => pink ? const Color(0xff51213c) : routineInk;
  Color get muted => pink ? const Color(0xff80546c) : routineMuted;
  Color get scrim => pink ? const Color(0x99400f2c) : const Color(0x99101c43);
  Color actionColor(bool night) => pink ? primary : routineBlue(night);
}

Future<void> notificationDialog(
  BuildContext context, {
  ProfileLook look = ProfileLook.classic,
}) async {
  if (ModalRoute.of(context)?.isCurrent != true) return;
  final result = await showDialog<ReminderAction>(
    context: context,
    barrierColor: look.scrim,
    builder: (context) {
      final dialog = NotificationDialogWidget(look: look);
      if (!look.pink) return dialog;
      final theme = Theme.of(context);
      return Theme(
        data: theme.copyWith(
          colorScheme: ColorScheme.fromSeed(seedColor: look.primary).copyWith(
            primary: look.primary,
            onSurface: look.ink,
            onSurfaceVariant: look.muted,
            surfaceContainerHigh: look.paper,
          ),
        ),
        child: dialog,
      );
    },
  );
  if (result == null || !context.mounted) return;
  await openReminder(context, result);
}

typedef _Entry = Map<String, dynamic>;
DateTime? _date(_Entry item) => DateTime.tryParse('${item['date']}')?.toLocal();

class NotificationDialogWidget extends StatefulWidget {
  const NotificationDialogWidget({super.key, this.look = ProfileLook.classic});
  final ProfileLook look;
  @override
  State<NotificationDialogWidget> createState() =>
      _NotificationDialogWidgetState();
}

class _NotificationDialogWidgetState extends State<NotificationDialogWidget> {
  List<_Entry>? _items;
  bool _error = false;
  ReminderAccess? _access;
  late final AppLifecycleListener _lifecycle;
  late final _changes = HivService.notificationChanges;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _load);
    _changes.addListener(_refresh);
    _load();
  }

  @override
  void dispose() {
    _changes.removeListener(_refresh);
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    final items = HivService.getNotifications();
    items.sort(
      (a, b) => (_date(b)?.millisecondsSinceEpoch ?? 0).compareTo(
        _date(a)?.millisecondsSinceEpoch ?? 0,
      ),
    );
    setState(() => _items = items);
    if (HivService.getUnseenNotificationCount() > 0) {
      unawaited(HivService.markNotificationsSeen().catchError(_failed));
    }
  }

  void _failed(Object error) {
    if (mounted) setState(() => _error = true);
  }

  Future<void> _load() async {
    try {
      await Notifications.syncPastNotifications();
      if (!mounted) return;
      _error = false;
      _refresh();
      final access = await Notifications.access();
      if (mounted && access != _access) setState(() => _access = access);
    } catch (e) {
      _failed(e);
    }
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: widget.look.pink ? widget.look.scrim : null,
      builder:
          (ctx) => AlertDialog(
            icon: Icon(
              Icons.notifications_off_outlined,
              color: widget.look.muted,
            ),
            title: Text(ctx.tr('inbox_clear_title')),
            content: Text(ctx.tr('inbox_clear_body')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(ctx.tr('cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(ctx.tr('clear_alerts')),
              ),
            ],
          ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await HivService.clearNotifications();
      await Notifications.clearDeliveredNotifications();
    } catch (e) {
      _failed(e);
    }
  }

  Future<void> _delete(_Entry item) async {
    setState(() => _items = List.of(_items!)..remove(item));
    try {
      await HivService.deleteNotification(item);
      final id = item['id']?.toString();
      if (id != null) {
        await Notifications.clearDeliveredNotifications(historyId: id);
      }
    } catch (e) {
      _failed(e);
    }
  }

  String _group(_Entry item, DateTime now) {
    final day = _date(item);
    if (DateUtils.isSameDay(day, now)) return 'today_label';
    if (DateUtils.isSameDay(day, DateTime(now.year, now.month, now.day - 1))) {
      return 'yesterday_label';
    }
    return 'inbox_earlier';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final items = _items;
    final now = DateTime.now();
    final access = _access;
    final look = widget.look;
    return Dialog(
      backgroundColor: look.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: math.min(640, size.height * .86),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Header(look: look),
            Flexible(
              child:
                  _error
                      ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Text(
                                context.tr('inbox_error'),
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: _load,
                                child: Text(context.tr('inbox_retry')),
                              ),
                            ],
                          ),
                        ),
                      )
                      : items == null
                      ? const Center(child: CircularProgressIndicator())
                      : CustomScrollView(
                        shrinkWrap: true,
                        slivers: [
                          if (access != null &&
                              access != ReminderAccess.enabled)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  14,
                                  14,
                                  0,
                                ),
                                child: Material(
                                  borderRadius: BorderRadius.circular(16),
                                  color: const Color(0xfffff3d9),
                                  child: ListTile(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    leading: Icon(
                                      access == ReminderAccess.disabled
                                          ? Icons.notifications_off_outlined
                                          : Icons.alarm_rounded,
                                      color: const Color(0xff86500d),
                                    ),
                                    title: Text(
                                      context.tr(
                                        access == ReminderAccess.disabled
                                            ? 'alerts_off'
                                            : 'alerts_flexible',
                                      ),
                                      style: const TextStyle(
                                        color: Color(0xff704309),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap:
                                        () => Notifications.openSettings(
                                          access,
                                        ).catchError(_failed),
                                  ),
                                ),
                              ),
                            ),
                          if (items.isEmpty)
                            SliverToBoxAdapter(
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(26),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox.square(
                                        dimension: 122,
                                        child: AnimatedTooth(
                                          look: look,
                                          status: ToothStatus.happy,
                                          onTap: () {},
                                        ),
                                      ),
                                      Text(
                                        context.tr('caught_up'),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: look.ink,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        context.tr('inbox_hint'),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: look.muted),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                              sliver: SliverList.builder(
                                itemCount: items.length,
                                itemBuilder: (context, index) {
                                  final item = items[index];
                                  final group = _group(item, now);
                                  final heading =
                                      index == 0 ||
                                      _group(items[index - 1], now) != group;
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (heading)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 4,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  context.tr(group),
                                                  style: TextStyle(
                                                    color: look.ink,
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              if (index == 0)
                                                Flexible(
                                                  child: TextButton(
                                                    onPressed: _clear,
                                                    style: TextButton.styleFrom(
                                                      foregroundColor: look
                                                          .actionColor(false),
                                                    ),
                                                    child: Text(
                                                      context.tr(
                                                        'clear_alerts',
                                                      ),
                                                      textAlign:
                                                          TextAlign.center,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        child: Dismissible(
                                          key: ValueKey((
                                            item['id'],
                                            item['date'],
                                            index,
                                          )),
                                          direction:
                                              DismissDirection.endToStart,
                                          onDismissed: (_) => _delete(item),
                                          background: Container(
                                            alignment: Alignment.centerRight,
                                            padding: const EdgeInsets.only(
                                              right: 22,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xffdd4762),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Icon(
                                              Icons.delete_outline_rounded,
                                              color: Colors.white,
                                            ),
                                          ),
                                          child: _ReminderCard(
                                            look: look,
                                            item: item,
                                            earlier: group == 'inbox_earlier',
                                            onDelete: () => _delete(item),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.look});
  final ProfileLook look;
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors:
              look.pink
                  ? [look.background.first, look.background.last]
                  : const [Color(0xff1054d6), Color(0xff287dfa)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 15, 8, 15),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.white24,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration:
                    MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 780),
                builder:
                    (_, v, child) => Transform.rotate(
                      alignment: Alignment.topCenter,
                      angle: .34 * math.sin(v * 6 * math.pi) * (1 - v),
                      child: child,
                    ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.tr('notifications'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: context.tr('dismiss'),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.look,
    required this.item,
    required this.earlier,
    required this.onDelete,
  });
  final _Entry item;
  final ProfileLook look;
  final bool earlier;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final action = ReminderAction.fromHistory(item['id']?.toString());
    final slot = action == null ? null : reminderSlot(action);
    final done = slot?.isCompleted == true || item['status'] == 'done';
    final missed = !done && item['status'] == 'missed';
    final night = action?.session == 'Night';
    final color = look.actionColor(night);
    final statusColor =
        done
            ? const Color(0xff00775c)
            : missed
            ? const Color(0xffae451c)
            : color;
    final title =
        action == null
            ? item['title']?.toString() ?? context.tr('notifications')
            : context.tr(night ? 'night_routine' : 'morning_routine');
    final date = _date(item);
    final clock =
        date == null
            ? ''
            : localization.time(
              "${(date.hour + 11) % 12 + 1}:${date.minute.toString().padLeft(2, '0')} ${date.hour < 12 ? 'AM' : 'PM'}",
            );
    final time =
        earlier && date != null
            ? '${MaterialLocalizations.of(context).formatCompactDate(date)}  ·  $clock'
            : clock;
    final editable =
        action != null && slot != null && action.canEdit(slot, DateTime.now());
    void open() {
      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, action);
      }
    }

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: look.pink ? look.border : const Color(0xffdee8fa),
        ),
      ),
      child: InkWell(
        onTap: slot?.isEnabled == true ? open : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor:
                          action == null
                              ? look.surface
                              : night
                              ? (look.pink
                                  ? look.surface
                                  : const Color(0xffefedff))
                              : const Color(0xfffff4d7),
                      child: Icon(
                        action == null
                            ? Icons.notifications_rounded
                            : night
                            ? Icons.nightlight_round
                            : Icons.wb_sunny_rounded,
                        color:
                            action != null && !night
                                ? const Color(0xffe99106)
                                : color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            color: look.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (time.isNotEmpty)
                              Text(
                                time,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: look.muted,
                                ),
                              ),
                            if (action != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: .09),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  context.tr(
                                    done
                                        ? 'done'
                                        : missed
                                        ? 'brushing_missed'
                                        : 'inbox_due',
                                  ),
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onDelete,
                    tooltip: context.tr('inbox_dismiss'),
                    icon: Icon(
                      Icons.close_rounded,
                      color: look.muted,
                      size: 19,
                    ),
                  ),
                ],
              ),
              if (action == null && item['body'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 6),
                  child: Text(
                    item['body'].toString(),
                    style: TextStyle(color: look.muted),
                  ),
                ),
              if (action != null && slot?.isEnabled == true)
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 6),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: open,
                        style: TextButton.styleFrom(
                          foregroundColor: color,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(Icons.arrow_outward_rounded, size: 17),
                        label: Text(context.tr('view_app')),
                      ),
                      if (editable)
                        FilledButton.icon(
                          onPressed:
                              () => Navigator.pop(
                                context,
                                ReminderAction.brush(
                                  action.dateKey,
                                  action.session,
                                  edit: true,
                                ),
                              ),
                          style: FilledButton.styleFrom(
                            backgroundColor: color,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.edit_calendar_rounded,
                            size: 18,
                          ),
                          label: Text(context.tr('reschedule')),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
