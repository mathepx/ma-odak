// Ma (間) — odak için sade bir alan.
// Ana ekran: ortada ensō ve süre, altında tek iş, en altta tek düğme. Gerisi alttan açılan sayfalarda.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'araclar.dart';
import 'enso.dart';
import 'masa.dart';
import 'odak.dart';
import 'sayfalar.dart';
import 'sistem.dart';
import 'tema.dart';

final odak = Odak();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, systemNavigationBarColor: Renk.sumi, statusBarIconBrightness: Brightness.light));
  await Sistem.baslat();
  await odak.yukle();
  runApp(const MaUygulama());
  Sistem.izinIste();
}

class MaUygulama extends StatelessWidget {
  const MaUygulama({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(title: 'Ma', debugShowCheckedModeBanner: false, theme: maTema(), home: const AnaEkran());
}

class AnaEkran extends StatelessWidget {
  const AnaEkran({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListenableBuilder(listenable: odak, builder: (context, _) {
            final o = odak, w = MediaQuery.sizeOf(context).width;
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: Column(children: [
                Row(children: [
                  const Hanko(),
                  const Spacer(),
                  if (o.evre == Evre.hazir)
                    InkWell(onTap: () => yontemSayfasi(context, o), borderRadius: BorderRadius.circular(6),
                        child: Padding(padding: const EdgeInsets.all(6),
                            child: Text('${o.yontem.ad.toUpperCase()}  ▾', style: Yazi.etiket)))
                  else
                    Text(o.yontem == Yontem.pomodoro ? 'TUR ${o.tur + (o.odakta ? 1 : 0)} / ${o.ayar.pomTur}' : o.yontem.ad.toUpperCase(),
                        style: Yazi.etiket),
                ]),
                const Spacer(flex: 2),
                Text(_evreAdi(o), style: Yazi.etiket.copyWith(color: o.odakta && o.calisiyor ? Renk.shu : o.molada ? Renk.matcha : Renk.kul)),
                const SizedBox(height: 18),
                Enso(
                  ilerleme: o.ilerleme, tohum: o.tohum, boyut: (w - 48).clamp(220, 340),
                  renk: o.molada ? Renk.matcha : Renk.washi,
                  child: Text(sureYaz(o.evre == Evre.hazir ? o.odakSuresi : o.gosterilen),
                      style: Yazi.dev.copyWith(color: o.calisiyor || o.evre == Evre.hazir ? Renk.washi : Renk.kul)),
                ),
                const SizedBox(height: 26),
                InkWell(
                  onTap: () => islerSayfasi(context, o),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(o.isim?.metin ?? 'Tek bir iş seç', textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: Yazi.buyuk.copyWith(color: o.isim == null ? Renk.kul : Renk.washi))),
                ),
                const SizedBox(height: 6),
                Text(_fisilti(o), textAlign: TextAlign.center, style: Yazi.kucuk),
                const Spacer(flex: 2),
                _Denetim(o),
                const SizedBox(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _Ikon(Icons.graphic_eq, 'Ses', o.ses.caliyor != null, () => sesSayfasi(context, o)),
                  _Ikon(Icons.nightlight_outlined, 'Masa', false,
                      () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MasaModu(o)))),
                  _Ikon(Icons.timer_outlined, 'Araçlar', false,
                      () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Araclar()))),
                  _Ikon(Icons.calendar_view_week_outlined, 'Hafta', false, () => haftaSayfasi(context, o)),
                  _Ikon(Icons.tune, 'Ayarlar', false, () => ayarSayfasi(context, o)),
                ]),
              ]),
            );
          }),
        ),
      );

  String _evreAdi(Odak o) => switch (o.evre) {
        Evre.hazir => 'HAZIR',
        Evre.odak => o.calisiyor ? 'ODAK' : 'DURAKLATILDI',
        Evre.mola => 'MOLA',
        Evre.uzunMola => 'UZUN MOLA',
        Evre.devam => 'İKİ DAKİKA TAMAM',
      };

  // Ekranın en alttaki tek nazik cümlesi: duruma göre değişir
  String _fisilti(Odak o) {
    if (o.evre == Evre.devam) return 'Başlamak en zor kısımdı. Devam etmek ister misin?';
    if (o.molada) return 'Nefes al. Gözlerini uzağa çevir.';
    if (o.odakta) return o.yontem.aciklama;
    if (o.gunBitti) return 'Bugünlük yeter. Yarın yine buradayız.';
    if (o.ikinciKacirma) return 'Dün ara verdin. Bugün iki dakika yeter.';
    if (o.ayar.baglanti.isNotEmpty) return '${o.ayar.baglanti} odaklanırım.';
    return o.yontem.aciklama;
  }
}

class _Denetim extends StatelessWidget {
  const _Denetim(this.o);
  final Odak o;
  @override
  Widget build(BuildContext context) {
    if (o.evre == Evre.devam) {
      return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        SadeDugme('Bırak', onTap: o.sifirla, renk: Renk.kul),
        const SizedBox(width: 24),
        _AnaDugme(Icons.arrow_forward, o.basla, vurgulu: true),
        const SizedBox(width: 24),
        const SizedBox(width: 60),
      ]);
    }
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      SizedBox(width: 84, child: o.evre != Evre.hazir
          ? SadeDugme(o.odakta && o.yontem == Yontem.akis ? 'Bitir' : o.molada ? 'Atla' : 'Bırak', onTap: o.bitir, renk: Renk.kul)
          : null),
      const SizedBox(width: 12),
      _AnaDugme(o.calisiyor ? Icons.pause : Icons.play_arrow, o.calisiyor ? o.duraklat : o.basla, vurgulu: !o.calisiyor),
      const SizedBox(width: 96),
    ]);
  }
}

class _AnaDugme extends StatelessWidget {
  const _AnaDugme(this.ikon, this.onTap, {this.vurgulu = false});
  final IconData ikon;
  final VoidCallback onTap;
  final bool vurgulu;
  @override
  Widget build(BuildContext context) => InkResponse(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        radius: 44,
        child: Container(
          width: 76, height: 76,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: vurgulu ? Renk.washi : Renk.cizgi, width: 1.2)),
          child: Icon(ikon, size: 30, color: Renk.washi),
        ),
      );
}

class _Ikon extends StatelessWidget {
  const _Ikon(this.ikon, this.ad, this.etkin, this.onTap);
  final IconData ikon;
  final String ad;
  final bool etkin;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true, label: ad,
        child: InkResponse(onTap: onTap, radius: 26,
            child: Padding(padding: const EdgeInsets.all(10), child: Icon(ikon, size: 22, color: etkin ? Renk.shu : Renk.kul))),
      );
}
