import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils/app_utils.dart';
import '../l10n/localization_service.dart';
import '../models/schedule_model.dart';
import '../service/hive_service.dart';
import 'reminder_action.dart';

class BrushReminder {
  const BrushReminder(this.action,this.at,this.time);
  final ReminderAction action;
  final DateTime at;
  final String time;

  // Unlike a rolling index, this remains the same after a midnight refresh.
  int get id => 20000 + DateTime.utc(at.year,at.month,at.day)
      .difference(DateTime.utc(2020)).inDays*2 + (action.session=='Night'?1:0);

  String get title => action.session=='Morning'
    ? "☀️ ${localization.t('morning_routine')}"
    : "🌙 ${localization.t('night_routine')}";
  String get body => "${localization.t('brush_alert')}  ·  ${localization.time(time)}";

  static BrushReminder? from(ScheduleModel schedule){
    if(!schedule.isEnabled)return null;
    final action=ReminderAction.parse('brush:${schedule.dateKey}:${schedule.title}');
    if(action==null)return null;
    final date=DateTime.parse(schedule.dateKey);
    final match=RegExp(r'^(\d{1,2}):(\d\d)\s*(AM|PM)?$')
      .firstMatch(schedule.time.trim().toUpperCase());
    if(match==null)return null;
    var hour=int.parse(match[1]!);
    final minute=int.parse(match[2]!);
    if(hour>23||minute>59)return null;
    if(match[3]!=null){
      if(hour<1||hour>12)return null;
      hour=hour%12+(match[3]=='PM'?12:0);
    }
    return BrushReminder(action,DateTime(date.year,date.month,date.day,hour,minute),schedule.time);
  }
}

class Notifications {
  static final _plugin=FlutterLocalNotificationsPlugin();
  // Referenced by name, so it must also be listed in res/raw/keep.xml.
  static const _icon = 'ic_notification';
  static const _channel='brush_reminder_daily';
  static String get _name => localization.t('brush_channel');
  static String get _description => localization.t('brush_channel_desc');

  static Future<void> init()async{
    tz.initializeTimeZones();
    try{
      final zone=await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    }catch(_){
      tz.setLocalLocation(tz.getLocation('Asia/Colombo'));
    }

    await _initializeActions(requestPermissions: true);

    final launch=await _plugin.getNotificationAppLaunchDetails();
    if(launch?.didNotificationLaunchApp==true&&launch?.notificationResponse!=null){
      ReminderAction.receive(launch!.notificationResponse!);
    }

    final android=_plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if(android!=null){
      await android.requestNotificationsPermission();
      await android.requestExactAlarmsPermission();
      await android.createNotificationChannel(AndroidNotificationChannel(
        _channel,_name,description:_description,importance:Importance.high,
      ));
    }
  }
  static Future<void> _initializeActions({bool requestPermissions = false}) async {
    final ios = DarwinInitializationSettings(
      requestAlertPermission: requestPermissions,
      requestSoundPermission: requestPermissions,
      requestBadgePermission: requestPermissions,
      notificationCategories: [
        DarwinNotificationCategory(ReminderAction.category, actions: [
          for (final key in [ReminderAction.reschedule, ReminderAction.view])
            DarwinNotificationAction.plain(key, localization.t(key),
                options: const {DarwinNotificationActionOption.foreground}),
        ]),
      ],
    );
    await _plugin.initialize(InitializationSettings(
      android: const AndroidInitializationSettings(_icon),
      iOS: ios,
    ), onDidReceiveNotificationResponse: ReminderAction.receive);
  }

  static Future<void> refreshLanguage() async {
    if (_plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>() != null) {
      await _initializeActions();
    }
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(AndroidNotificationChannel(
      _channel, _name, description: _description, importance: Importance.high,
    ));
    await scheduleDailyReminders();
  }

  static NotificationDetails reminderDetails(String body,{bool dentist=false}){
    return NotificationDetails(
      android:AndroidNotificationDetails(
        dentist?'dentist_visits':_channel,dentist?localization.t('dentist_channel'):_name,
        channelDescription:dentist?null:_description,
        icon:_icon,
        largeIcon:const DrawableResourceAndroidBitmap(_icon),
        color:const Color(0xFF1268F3),
        category:AndroidNotificationCategory.reminder,
        styleInformation:BigTextStyleInformation(body),
        importance:Importance.high,priority:Priority.high,
        actions:[
          for(final key in [ReminderAction.reschedule,ReminderAction.view])
            AndroidNotificationAction(key,localization.t(key),
              showsUserInterface:true,cancelNotification:true),
        ],
      ),
      iOS:const DarwinNotificationDetails(
        categoryIdentifier:ReminderAction.category,
        presentAlert:true,presentSound:true,presentBadge:true,
      ),
    );
  }

  static Future<void> cancelSpecificDeliveredNotification(
    Map<String, dynamic> item,
  ) async {
    try {
      final rawId = item['id'];
      if (rawId == null) return;

      final notificationId =
          rawId is int ? rawId : int.tryParse(rawId.toString());
      if (notificationId == null) return;

      await _plugin.cancel(notificationId);
    } catch (error) {
      debugPrint('Error cancelling notification: $error');
    }
  }

  static Future<void> cancelAppointment(int id)=>_plugin.cancel(id);
  static Future<bool> scheduleAppointment({
    required int id,required String visitId,required DateTime when,
    required String title,required String body,
  })async{
    if(!when.isAfter(DateTime.now()))return false;
    final android=_plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final ios=_plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if(android!=null){
      if(await android.areNotificationsEnabled()!=true||
        await android.canScheduleExactNotifications()!=true){
        return false;
      }
    }else if(ios!=null){
      if((await ios.checkPermissions())?.isEnabled!=true)return false;
    }else{return false;}
    await _schedule(id,when,title,body,ReminderAction.visit(visitId),AndroidScheduleMode.exactAllowWhileIdle);
    return true;
  }

  static Future<void> _schedule(int id,DateTime when,String title,String body,ReminderAction action,AndroidScheduleMode mode){
    return _plugin.zonedSchedule(id,title,body,tz.TZDateTime.from(when,tz.local),
      reminderDetails(body,dentist:action.visitId!=null),
      payload:action.payload,androidScheduleMode:mode,
      uiLocalNotificationDateInterpretation:UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static List<BrushReminder> upcoming(Iterable<ScheduleModel> slots,DateTime now){
    final result=<int,BrushReminder>{};
    for(final slot in slots){
      if(slot.isCompleted)continue;
      final reminder=BrushReminder.from(slot);
      if(reminder!=null&&reminder.at.isAfter(now)){
        result[reminder.id]=reminder;
      }
    }
    return result.values.toList();
  }

  // Serialize refreshes. A second save must win even if the first alarm
  // update is still waiting on the platform channel.
  static Future<void> _queue=Future.value();
  static Future<void> scheduleDailyReminders(){
    final update=_queue.then((_)=>_refresh());
    _queue=update.catchError((Object e)=>debugPrint('Reminder update failed: $e'));
    return update;
  }

  static Future<void> _refresh()async{
    final now=DateTime.now();
    final slots=<ScheduleModel>[];
    for(var i=0;i<7;i++){
      final date=DateTime(now.year,now.month,now.day+i);
      slots.addAll(HivService.getSchedulesForDate(AppUtils.dateKey(date)));
    }
    await syncPastNotifications();
    final reminders=upcoming(slots,now);
    final ids=reminders.map((e)=>e.id).toSet();
    for(final request in await _plugin.pendingNotificationRequests()){
      final legacy=request.id>=1001&&request.id<=1066;
      if(legacy||(_isBrushId(request.id)&&!ids.contains(request.id))){
        await _plugin.cancel(request.id);
      }
    }
    final android=_plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final mode=android!=null && await android.canScheduleExactNotifications()!=true
      ? AndroidScheduleMode.inexactAllowWhileIdle:AndroidScheduleMode.exactAllowWhileIdle;
    for(final reminder in reminders){
      if(!reminder.at.isAfter(DateTime.now()))continue;
      await _schedule(reminder.id,reminder.at,reminder.title,reminder.body,reminder.action,mode);
    }
  }

  static bool _isBrushId(int id)=>id>=20000&&id<100000;

  static Future<void> finishRoutine(ScheduleModel slot) async {
    final reminder = BrushReminder.from(slot);
    if (reminder == null) return;
    try {
      await _plugin.cancel(reminder.id);
      await syncPastNotifications();
    } catch (error) {
      debugPrint('Could not dismiss reminder: $error');
    }
  }

  static Future<void> syncPastNotifications()async{
    final now=DateTime.now();
    final first=DateUtils.dateOnly(HivService.getOrSetAppStartDate());
    final cleared=HivService.getLastClearAllTime();
    final deleted=HivService.getDeletedNotificationIds()
      .map((id)=>ReminderAction.fromHistory(id)?.historyId??id).toSet();
    final history=HivService.getNotifications();
    final items=<String,Map<String,dynamic>>{};
    // Convert older 1 hour, 30 minute and missed entries to one card.
    for(final item in history){
      final id=item['id']?.toString();
      final action=ReminderAction.fromHistory(id);
      if(action==null){
        items[id??'other_${items.length}']=item;
      }else if(!deleted.contains(action.historyId)){
        items.putIfAbsent(action.historyId,()=>{...item,'id':action.historyId});
      }
    }
    for(var i=0;i<7;i++){
      final day=DateTime(now.year,now.month,now.day-i);
      if(day.isBefore(first))break;
      for(final slot in HivService.peekSchedulesForDate(AppUtils.dateKey(day))){
        final reminder=BrushReminder.from(slot);
        if(reminder==null)continue;
        final id=reminder.action.historyId;
        final existing=items[id];
        if(!slot.isCompleted&&reminder.at.isAfter(now)){
          items.remove(id);
          continue;
        }
        final completed=slot.isCompleted;
        final wasDone=existing?['status']=='done';
        final time=completed && wasDone ? DateTime.tryParse('${existing?['date']}')??now :
          completed && reminder.at.isAfter(now)?now:reminder.at;
        if(deleted.contains(id)|| (cleared!=null&&!time.isAfter(cleared)))continue;
        final missed=!completed && now.difference(reminder.at).inMinutes>=10;
        items[id]={
          'id':id,'title':reminder.title,'body':reminder.body,'date':time.toIso8601String(),
          'status':completed?'done':missed?'missed':'due',
        };
      }
    }
    await HivService.replaceNotifications(items.values.toList());
  }

  static Future<void> clearDeliveredNotifications({String? historyId})async{
    try{
      final pending=(await _plugin.pendingNotificationRequests()).map((p)=>p.id).toSet();
      for(final item in await _plugin.getActiveNotifications()){
        final id=item.id;
        if(id==null||pending.contains(id)||!_isBrushId(id))continue;
        if(historyId!=null){
          final action=ReminderAction.fromHistory(historyId);
          if(action==null)continue;
          final at=DateTime.parse(action.dateKey!);
          if(BrushReminder(action,at,'').id!=id)continue;
        }
        await _plugin.cancel(id);
      }
    }catch(e){debugPrint('Could not dismiss delivered notifications: $e');}
  }
}
