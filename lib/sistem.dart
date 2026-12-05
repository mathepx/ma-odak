// Android sistemiyle bağlantı: kilit ekranındaki süre bildirimi, oturum sonu uyarısı,
// Rahatsız Etme (odak sırasında) ve masa modunda kilit ekranının üstünde görünme.
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzv;
import 'package:timezone/timezone.dart' as tz;

class Sistem {
  static const _kanal = MethodChannel('ma/sistem');
  static final _b = FlutterLocalNotificationsPlugin();
  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _b.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  static const _surId = 1, _sonId = 2;
  static const _shu = Color(0xFFC8432B); // bildirim vurgusu
  static bool _dndBizde = false; // Rahatsız Etme'yi biz açtıysak yalnızca o zaman kapatırız

  static Future<void> baslat() async {
    tzv.initializeTimeZones();
    await _b.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('ic_bildirim')));
  }

  static Future<void> izinIste() async {
    await _android?.requestNotificationsPermission();
  }

  // Sessiz, kalıcı bildirim: kilit ekranında geri sayan (ya da ileri sayan) süre
  static Future<void> surBildirimi({required String baslik, required String metin, required DateTime hedef, required bool geriSay}) =>
      _b.show(
        id: _surId, title: baslik, body: metin,
        notificationDetails: NotificationDetails(android: AndroidNotificationDetails(
          'oturum', 'Süren oturum',
          channelDescription: 'Odak ya da mola sürerken kilit ekranında süreyi gösterir',
          importance: Importance.low, priority: Priority.low, ongoing: true, autoCancel: false, onlyAlertOnce: true,
          showWhen: true, when: hedef.millisecondsSinceEpoch, usesChronometer: true, chronometerCountDown: geriSay,
          visibility: NotificationVisibility.public, category: AndroidNotificationCategory.stopwatch, silent: true, color: _shu,
        )),
      );

  // Oturum sonu: uygulama arka planda ya da ekran kilitliyken de zamanında çalar
  static Future<void> sonuZamanla(DateTime ne, String baslik, String metin) async {
    final kesin = await _android?.canScheduleExactNotifications() ?? false;
    await _b.zonedSchedule(
      id: _sonId, title: baslik, body: metin,
      scheduledDate: tz.TZDateTime.from(ne.toUtc(), tz.UTC),
      androidScheduleMode: kesin ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(android: AndroidNotificationDetails(
        'son', 'Oturum sonu',
        channelDescription: 'Odak ya da mola bittiğinde haber verir',
        importance: Importance.high, priority: Priority.high, visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.alarm, color: _shu,
      )),
    );
  }

  static Future<void> temizle() async { await _b.cancel(id: _surId); await _b.cancel(id: _sonId); }

  static Future<void> kilitUstunde(bool acik) => _kanal.invokeMethod('kilitUstunde', {'acik': acik});
  static Future<bool> rahatsizEtmeIzni() async => await _kanal.invokeMethod<bool>('rahatsizEtmeIzni') ?? false;
  static Future<void> rahatsizEtmeIzniIste() => _kanal.invokeMethod('rahatsizEtmeIzniIste');

  static Future<void> odakSessizligi(bool acik) async {
    if (acik) {
      if (await _kanal.invokeMethod<bool>('rahatsizEtmeAcikMi') == true) return; // kullanıcı zaten açmış
      _dndBizde = await _kanal.invokeMethod<bool>('rahatsizEtme', {'acik': true}) ?? false;
    } else if (_dndBizde) {
      await _kanal.invokeMethod('rahatsizEtme', {'acik': false});
      _dndBizde = false;
    }
  }
}
