// Uygulamanın durumu: yöntemler, oturum akışı, işler, ayarlar ve kayıtlar (cihazda saklanır).
// Süreler duvar saatinden hesaplanır (başlangıç anı + biriken süre); uygulama arka planda kalsa da doğrudur.
//
// Yöntemler — geleneksel teknikler:
//   Pomodoro (Cirillo): 25 dk odak, 5 dk mola, 4 turda bir uzun mola
//   Akış (Flowtime): süre sınırı yok; bitirdiğinde odak süresinin beşte biri kadar mola
//   Derin çalışma: 90 dk odak, 20 dk mola (yaklaşık 90 dakikalık dikkat döngüsü)
//   İki dakika (Atomic Habits, "iki dakika kuralı"): yalnızca başla; sonra devam etmeyi seç
// Felsefe:
//   Dört Bin Hafta: aynı anda en çok 3 iş; günlük "yeter" çizgisi; zincir suçluluğu yok
//   Kaizen / Atomic Habits: alışkanlık bağlama ("…sonra odaklanırım"), iki kez üst üste kaçırmama
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'ses.dart';
import 'sistem.dart';

enum Yontem {
  pomodoro('Pomodoro', '25 dk odak · 5 dk mola'),
  akis('Akış', 'Süre sınırı yok · bitince mola'),
  derin('Derin çalışma', '90 dk odak · 20 dk mola'),
  ikiDakika('İki dakika', 'Yalnızca başla · sonra karar ver');

  const Yontem(this.ad, this.aciklama);
  final String ad, aciklama;
}

enum Evre { hazir, odak, mola, uzunMola, devam }

class Is {
  Is(this.id, this.metin, {this.simdi = true, this.bitti, this.dakika = 0});
  final String id;
  String metin;
  bool simdi;        // "Şimdi" (en çok 3) ya da "Sonra"
  DateTime? bitti;
  int dakika;        // bu işe verilen toplam odak
  Map<String, dynamic> json() => {'id': id, 'm': metin, 's': simdi, 'b': bitti?.toIso8601String(), 'd': dakika};
  static Is jsondan(Map<String, dynamic> j) => Is(j['id'], j['m'], simdi: j['s'] ?? true, bitti: j['b'] == null ? null : DateTime.parse(j['b']), dakika: j['d'] ?? 0);
}

class Ayarlar {
  int pomOdak = 25, pomMola = 5, pomUzun = 15, pomTur = 4, derinOdak = 90, derinMola = 20;
  bool sesOtomatik = false, sessizlik = false;
  Ses sesTur = Ses.kahverengi;
  double sesSeviye = .6;
  int gunSonu = 18 * 60;     // dakika; 0 = kapalı
  String baglanti = '';      // alışkanlık bağlama: "Kahvemi koyduktan sonra"
  Map<String, dynamic> json() => {'po': pomOdak, 'pm': pomMola, 'pu': pomUzun, 'pt': pomTur, 'do': derinOdak, 'dm': derinMola,
    'so': sesOtomatik, 'ss': sessizlik, 'st': sesTur.name, 'sv': sesSeviye, 'gs': gunSonu, 'bg': baglanti};
  void yukle(Map<String, dynamic> j) {
    pomOdak = j['po'] ?? pomOdak; pomMola = j['pm'] ?? pomMola; pomUzun = j['pu'] ?? pomUzun; pomTur = j['pt'] ?? pomTur;
    derinOdak = j['do'] ?? derinOdak; derinMola = j['dm'] ?? derinMola; sesOtomatik = j['so'] ?? sesOtomatik;
    sessizlik = j['ss'] ?? sessizlik; sesTur = Ses.values.firstWhere((s) => s.name == j['st'], orElse: () => sesTur);
    sesSeviye = (j['sv'] ?? sesSeviye).toDouble(); gunSonu = j['gs'] ?? gunSonu; baglanti = j['bg'] ?? baglanti;
  }
}

String gunAnahtari(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Odak extends ChangeNotifier {
  final ayar = Ayarlar();
  final ses = SesCalar();
  final isler = <Is>[];
  final gunluk = <String, int>{}; // gün -> odak dakikası
  Yontem yontem = Yontem.pomodoro;
  Evre evre = Evre.hazir;
  bool calisiyor = false;
  int tur = 0;                    // döngüdeki tamamlanan odak sayısı
  String? seciliIs;
  int tohum = 1;                  // her odak oturumunun kendine özgü ensō'su
  DateTime? _bas;
  Duration _biriken = Duration.zero;
  Duration? hedef;                // null: ileri say (Akış)
  int _kayitli = 0;               // bu odak oturumunda zaten kaydedilen dakika (iki dakika → devam)
  Timer? _tik;

  // ---------- Süre ----------
  Duration get gecen => _biriken + (calisiyor && _bas != null ? DateTime.now().difference(_bas!) : Duration.zero);
  Duration get gosterilen => hedef == null ? gecen : (hedef! - gecen).isNegative ? Duration.zero : hedef! - gecen;
  double get ilerleme {
    if (evre == Evre.hazir) return 0;
    if (hedef == null) return (gecen.inSeconds % 3600) / 3600; // Akış: ensō saatte bir tamamlanır
    return hedef!.inSeconds == 0 ? 1 : gecen.inSeconds / hedef!.inSeconds;
  }
  bool get odakta => evre == Evre.odak;
  bool get molada => evre == Evre.mola || evre == Evre.uzunMola;
  Duration get odakSuresi => Duration(minutes: switch (yontem) {
        Yontem.pomodoro => ayar.pomOdak, Yontem.derin => ayar.derinOdak, Yontem.ikiDakika => 2, Yontem.akis => 0 });
  Is? get isim => isler.where((i) => i.id == seciliIs && i.bitti == null).firstOrNull;
  List<Is> get simdiler => isler.where((i) => i.simdi && i.bitti == null).toList();
  List<Is> get sonralar => isler.where((i) => !i.simdi && i.bitti == null).toList();

  // ---------- Akış ----------
  Future<void> yontemSec(Yontem y) async { if (evre != Evre.hazir) return; yontem = y; tur = 0; notifyListeners(); await _kaydet(); }

  Future<void> basla() async {
    if (evre == Evre.hazir || evre == Evre.devam) {
      if (evre == Evre.devam) { // iki dakikadan sonra: pomodoro'nun kalanıyla sürdür
        yontem = Yontem.pomodoro; _biriken = const Duration(minutes: 2); hedef = Duration(minutes: ayar.pomOdak); _kayitli = 2;
      } else {
        _biriken = Duration.zero; hedef = yontem == Yontem.akis ? null : odakSuresi; _kayitli = 0;
      }
      evre = Evre.odak; tohum = Random().nextInt(1 << 30);
    }
    _bas = DateTime.now(); calisiyor = true;
    _zamanlayici();
    await _sistemiGuncelle();
    notifyListeners();
  }

  Future<void> duraklat() async {
    _biriken = gecen; calisiyor = false; _tik?.cancel();
    await Sistem.temizle();
    if (odakta) { await ses.durdur(); await Sistem.odakSessizligi(false); }
    notifyListeners();
  }

  /// Akış'ta "Bitir": odağı kaydeder ve beşte biri kadar molaya geçer. Diğerlerinde oturumu bırakır.
  Future<void> bitir() async {
    if (odakta && yontem == Yontem.akis) {
      final dk = gecen.inMinutes;
      _odakKaydet(dk);
      await _molaya(Duration(minutes: (dk / 5).round().clamp(3, 30)));
      return;
    }
    await sifirla();
  }

  Future<void> sifirla() async {
    _tik?.cancel(); calisiyor = false; evre = Evre.hazir; _biriken = Duration.zero; hedef = null;
    await Sistem.temizle(); await ses.durdur(); await Sistem.odakSessizligi(false);
    notifyListeners();
  }

  void _zamanlayici() {
    _tik?.cancel();
    _tik = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (hedef != null && gecen >= hedef!) { _evreBitti(); } else { notifyListeners(); }
    });
  }

  Future<void> _evreBitti() async {
    _tik?.cancel();
    HapticFeedback.heavyImpact();
    if (odakta) {
      _odakKaydet(hedef!.inMinutes - _kayitli);
      if (yontem == Yontem.ikiDakika) {
        calisiyor = false; evre = Evre.devam;
        await Sistem.temizle(); await ses.durdur(); await Sistem.odakSessizligi(false);
        notifyListeners(); return;
      }
      tur++;
      final uzun = yontem == Yontem.pomodoro && tur % ayar.pomTur == 0;
      await _molaya(Duration(minutes: yontem == Yontem.derin ? ayar.derinMola : uzun ? ayar.pomUzun : ayar.pomMola), uzun: uzun);
    } else {
      // Moladan sonra kendiliğinden başlamaz: bir sonraki odağa geçiş bilinçli bir an (ma) olsun
      calisiyor = false; evre = Evre.hazir; _biriken = Duration.zero; hedef = null;
      await Sistem.temizle();
      notifyListeners();
    }
  }

  Future<void> _molaya(Duration d, {bool uzun = false}) async {
    evre = uzun ? Evre.uzunMola : Evre.mola; hedef = d; _biriken = Duration.zero; _bas = DateTime.now(); calisiyor = true;
    _zamanlayici();
    await _sistemiGuncelle();
    notifyListeners();
  }

  Future<void> _sistemiGuncelle() async {
    final kalan = hedef == null ? null : hedef! - gecen;
    final baslik = odakta ? (isim?.metin ?? 'Odak') : evre == Evre.uzunMola ? 'Uzun mola' : 'Mola';
    final metin = odakta ? '${yontem.ad} · odakta' : 'Nefes al. Ekrandan uzaklaş.';
    await Sistem.surBildirimi(baslik: baslik, metin: metin, geriSay: kalan != null,
        hedef: kalan != null ? DateTime.now().add(kalan) : DateTime.now().subtract(gecen));
    if (kalan != null) {
      await Sistem.sonuZamanla(DateTime.now().add(kalan),
          odakta ? 'Odak tamamlandı' : 'Mola bitti', odakta ? 'Güzel iş. Şimdi mola.' : 'Hazır olduğunda yeniden başla.');
    }
    if (odakta) {
      if (ayar.sesOtomatik && ses.caliyor == null) { await ses.sesAyarla(ayar.sesSeviye); await ses.cal(ayar.sesTur); }
      if (ayar.sessizlik) await Sistem.odakSessizligi(true);
    } else {
      if (ayar.sesOtomatik) await ses.durdur(); // mola sessizdir
      await Sistem.odakSessizligi(false);
    }
  }

  void _odakKaydet(int dk) {
    if (dk <= 0) return;
    final g = gunAnahtari(DateTime.now());
    gunluk[g] = (gunluk[g] ?? 0) + dk;
    isim?.dakika += dk;
    _kaydet();
  }

  // ---------- İşler ----------
  /// Dört Bin Hafta: aynı anda en çok üç iş. Dördüncüsü "Sonra"ya gider.
  bool isEkle(String metin) {
    final t = metin.trim(); if (t.isEmpty) return true;
    final yer = simdiler.length < 3;
    final i = Is(DateTime.now().microsecondsSinceEpoch.toString(), t, simdi: yer);
    isler.add(i); seciliIs ??= yer ? i.id : null;
    _kaydet(); notifyListeners();
    return yer;
  }
  bool simdiyeAl(Is i) { if (simdiler.length >= 3) return false; i.simdi = true; _kaydet(); notifyListeners(); return true; }
  void sonrayaAt(Is i) { i.simdi = false; if (seciliIs == i.id) seciliIs = null; _kaydet(); notifyListeners(); }
  void isBitir(Is i) { i.bitti = DateTime.now(); if (seciliIs == i.id) seciliIs = null; _kaydet(); notifyListeners(); }
  void isSec(Is i) { seciliIs = i.id; _kaydet(); notifyListeners(); }
  void isSil(Is i) { isler.remove(i); if (seciliIs == i.id) seciliIs = null; _kaydet(); notifyListeners(); }
  int get bugunBitenler => isler.where((i) => i.bitti != null && gunAnahtari(i.bitti!) == gunAnahtari(DateTime.now())).length;

  // ---------- Kayıt ve hafta ----------
  int dakika(DateTime g) => gunluk[gunAnahtari(g)] ?? 0;
  List<int> get sonYediGun => List.generate(7, (i) => dakika(DateTime.now().subtract(Duration(days: 6 - i))));
  /// Atomic Habits: bir kez kaçırmak kazadır, iki kez üst üste yeni bir alışkanlığın başlangıcıdır
  bool get ikinciKacirma => dakika(DateTime.now().subtract(const Duration(days: 1))) == 0 && dakika(DateTime.now()) == 0
      && gunluk.isNotEmpty;
  bool get gunBitti {
    if (ayar.gunSonu == 0) return false;
    final n = DateTime.now();
    return n.hour * 60 + n.minute >= ayar.gunSonu;
  }

  Future<void> ayarDegisti() async { await _kaydet(); notifyListeners(); }

  Future<void> _kaydet() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('ma', jsonEncode({'a': ayar.json(), 'i': isler.map((i) => i.json()).toList(), 'g': gunluk,
      'y': yontem.name, 's': seciliIs}));
  }

  Future<void> yukle() async {
    final p = await SharedPreferences.getInstance(), ham = p.getString('ma');
    if (ham != null) {
      final j = jsonDecode(ham) as Map<String, dynamic>;
      ayar.yukle(j['a'] ?? {});
      isler.addAll(((j['i'] ?? []) as List).map((e) => Is.jsondan(Map<String, dynamic>.from(e))));
      gunluk.addAll(Map<String, int>.from(j['g'] ?? {}));
      yontem = Yontem.values.firstWhere((y) => y.name == j['y'], orElse: () => Yontem.pomodoro);
      seciliIs = j['s'];
    }
    ses.ses = ayar.sesSeviye;
    notifyListeners();
  }

  // Masa modu: ekran açık kalır ve kilit ekranının üstünde görünür
  Future<void> masaModu(bool acik) async {
    acik ? await WakelockPlus.enable() : await WakelockPlus.disable();
    await Sistem.kilitUstunde(acik);
  }
}
