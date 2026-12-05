// Alttan açılan sayfalar: yöntem, işler, ses, hafta ve ayarlar. Her biri tek bir konuya ayrılmıştır.
import 'package:material_ui/material_ui.dart';
import 'odak.dart';
import 'ses.dart';
import 'sistem.dart';
import 'tema.dart';

Future<void> _sayfa(BuildContext context, String baslik, Widget Function(BuildContext) icerik) => showModalBottomSheet(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(c).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(baslik.toUpperCase(), style: Yazi.etiket),
          const SizedBox(height: 16),
          Flexible(child: icerik(c)),
        ]),
      ),
    );

Widget _satir(String baslik, String alt, {Widget? sag, VoidCallback? onTap, bool secili = false}) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 14),
              decoration: BoxDecoration(shape: BoxShape.circle, color: secili ? Renk.shu : Colors.transparent)),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(baslik, style: Yazi.govde),
            if (alt.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(alt, style: Yazi.kucuk)),
          ])),
          ?sag,
        ]),
      ),
    );

// ---------- Yöntem ----------
void yontemSayfasi(BuildContext context, Odak o) => _sayfa(context, 'Yöntem', (c) => Column(mainAxisSize: MainAxisSize.min, children: [
      for (final y in Yontem.values)
        _satir(y.ad, switch (y) {
          Yontem.pomodoro => '${o.ayar.pomOdak} dk odak · ${o.ayar.pomMola} dk mola · ${o.ayar.pomTur} turda bir ${o.ayar.pomUzun} dk',
          Yontem.derin => '${o.ayar.derinOdak} dk odak · ${o.ayar.derinMola} dk mola',
          _ => y.aciklama,
        }, secili: o.yontem == y, onTap: () { o.yontemSec(y); Navigator.pop(c); }),
    ]));

// ---------- İşler (Dört Bin Hafta: en çok üç) ----------
void islerSayfasi(BuildContext context, Odak o) {
  final yazi = TextEditingController();
  _sayfa(context, 'İşler', (c) => ListenableBuilder(listenable: o, builder: (c, _) {
    void ekle() {
      final yer = o.isEkle(yazi.text); yazi.clear();
      if (!yer) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Üç iş yeter. Bu iş "Sonra"ya eklendi.')));
    }
    return ListView(shrinkWrap: true, children: [
      Text('Aynı anda en çok üç iş. Hepsini yapamayız; neyi şimdi yapacağımızı seçeriz.', style: Yazi.kucuk),
      const SizedBox(height: 12),
      TextField(controller: yazi, style: Yazi.govde, textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: 'Yeni iş', suffixIcon: IconButton(icon: const Icon(Icons.add, color: Renk.washi), onPressed: ekle)),
          onSubmitted: (_) => ekle()),
      const SizedBox(height: 18),
      Text('ŞİMDİ  ${o.simdiler.length}/3', style: Yazi.etiket),
      for (final i in o.simdiler)
        _satir(i.metin, i.dakika > 0 ? '${i.dakika} dk odak' : '', secili: o.seciliIs == i.id,
            onTap: () { o.isSec(i); Navigator.pop(c); },
            sag: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(tooltip: 'Sonraya at', icon: const Icon(Icons.south, size: 18, color: Renk.kul), onPressed: () => o.sonrayaAt(i)),
              IconButton(tooltip: 'Bitti', icon: const Icon(Icons.check, size: 20, color: Renk.washi), onPressed: () => o.isBitir(i)),
            ])),
      if (o.simdiler.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('Henüz iş yok.', style: Yazi.kucuk)),
      if (o.sonralar.isNotEmpty) ...[
        const SizedBox(height: 18),
        Text('SONRA', style: Yazi.etiket),
        for (final i in o.sonralar)
          _satir(i.metin, '', sag: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(tooltip: 'Şimdiye al', icon: const Icon(Icons.north, size: 18, color: Renk.kul), onPressed: () {
              if (!o.simdiyeAl(i)) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Önce şimdiki işlerden birini bitir ya da sonraya at.')));
            }),
            IconButton(tooltip: 'Sil', icon: const Icon(Icons.close, size: 18, color: Renk.kul), onPressed: () => o.isSil(i)),
          ])),
      ],
      if (o.bugunBitenler > 0) Padding(padding: const EdgeInsets.only(top: 16), child: Text('Bugün ${o.bugunBitenler} iş bitirdin.', style: Yazi.kucuk)),
    ]);
  }));
}

// ---------- Ses ----------
void sesSayfasi(BuildContext context, Odak o) => _sayfa(context, 'Ses', (c) => StatefulBuilder(builder: (c, yenile) => Column(mainAxisSize: MainAxisSize.min, children: [
      for (final s in Ses.values)
        _satir(s.ad, s.aciklama, secili: o.ses.caliyor == s, onTap: () async {
          o.ses.caliyor == s ? await o.ses.durdur() : await o.ses.cal(s);
          o.ayar.sesTur = s; await o.ayarDegisti(); yenile(() {});
        }),
      const SizedBox(height: 8),
      Row(children: [
        const Icon(Icons.volume_down, color: Renk.kul, size: 20),
        Expanded(child: Slider(value: o.ses.ses, onChanged: (v) { o.ses.sesAyarla(v); o.ayar.sesSeviye = v; yenile(() {}); },
            onChangeEnd: (_) => o.ayarDegisti())),
        const Icon(Icons.volume_up, color: Renk.kul, size: 20),
      ]),
      SwitchListTile(contentPadding: EdgeInsets.zero, value: o.ayar.sesOtomatik,
          title: Text('Odakta kendiliğinden çal', style: Yazi.govde), subtitle: Text('Molada susar', style: Yazi.kucuk),
          onChanged: (v) { o.ayar.sesOtomatik = v; o.ayarDegisti(); yenile(() {}); }),
    ])));

// ---------- Hafta (kaizen: küçük ama sürekli) ----------
void haftaSayfasi(BuildContext context, Odak o) {
  final g = o.sonYediGun, enCok = g.fold(1, (a, b) => a > b ? a : b), toplam = g.fold(0, (a, b) => a + b);
  const gunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  _sayfa(context, 'Bu hafta', (c) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('${toplam ~/ 60} sa ${toplam % 60} dk odak', style: Yazi.buyuk),
    const SizedBox(height: 20),
    SizedBox(height: 120, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (var i = 0; i < 7; i++)
        Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (g[i] > 0) Text('${g[i]}', style: Yazi.kucuk.copyWith(fontSize: 11)),
          const SizedBox(height: 4),
          Container(width: 10, height: g[i] == 0 ? 2 : 6 + 70 * g[i] / enCok,
              decoration: BoxDecoration(color: i == 6 ? Renk.shu : Renk.washi.withValues(alpha: g[i] == 0 ? .2 : .8), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 8),
          Text(gunler[DateTime.now().subtract(Duration(days: 6 - i)).weekday - 1], style: Yazi.kucuk.copyWith(fontSize: 11)),
        ])),
    ])),
    const SizedBox(height: 18),
    Text(o.ikinciKacirma ? 'İki gün üst üste ara verme. Bugün iki dakikalık bir başlangıç yeter.'
        : 'Zincir değil, yön önemli. Bir günü kaçırmak sorun değil; iki kez üst üste kaçırmamaya çalış.', style: Yazi.kucuk),
  ]));
}

// ---------- Ayarlar ----------
void ayarSayfasi(BuildContext context, Odak o) {
  final baglanti = TextEditingController(text: o.ayar.baglanti);
  _sayfa(context, 'Ayarlar', (c) => StatefulBuilder(builder: (c, yenile) {
    Widget sayi(String ad, int deger, int min, int max, void Function(int) yaz) => Row(children: [
          Expanded(child: Text(ad, style: Yazi.govde)),
          IconButton(icon: const Icon(Icons.remove, size: 18, color: Renk.kul), onPressed: deger > min ? () { yaz(deger - 1); o.ayarDegisti(); yenile(() {}); } : null),
          SizedBox(width: 40, child: Text('$deger', textAlign: TextAlign.center, style: Yazi.govde)),
          IconButton(icon: const Icon(Icons.add, size: 18, color: Renk.kul), onPressed: deger < max ? () { yaz(deger + 1); o.ayarDegisti(); yenile(() {}); } : null),
        ]);
    final gs = o.ayar.gunSonu;
    return ListView(shrinkWrap: true, children: [
      Text('POMODORO', style: Yazi.etiket),
      sayi('Odak (dk)', o.ayar.pomOdak, 5, 90, (v) => o.ayar.pomOdak = v),
      sayi('Mola (dk)', o.ayar.pomMola, 1, 30, (v) => o.ayar.pomMola = v),
      sayi('Uzun mola (dk)', o.ayar.pomUzun, 5, 45, (v) => o.ayar.pomUzun = v),
      sayi('Uzun moladan önce tur', o.ayar.pomTur, 2, 8, (v) => o.ayar.pomTur = v),
      const SizedBox(height: 14),
      Text('DERİN ÇALIŞMA', style: Yazi.etiket),
      sayi('Odak (dk)', o.ayar.derinOdak, 45, 150, (v) => o.ayar.derinOdak = v),
      sayi('Mola (dk)', o.ayar.derinMola, 5, 45, (v) => o.ayar.derinMola = v),
      const SizedBox(height: 14),
      Text('SESSİZLİK', style: Yazi.etiket),
      SwitchListTile(contentPadding: EdgeInsets.zero, value: o.ayar.sessizlik,
          title: Text('Odakta Rahatsız Etme', style: Yazi.govde), subtitle: Text('Bildirimler odak boyunca susar; molada geri gelir', style: Yazi.kucuk),
          onChanged: (v) async {
            if (v && !await Sistem.rahatsizEtmeIzni()) { await Sistem.rahatsizEtmeIzniIste(); return; }
            o.ayar.sessizlik = v; await o.ayarDegisti(); yenile(() {});
          }),
      const SizedBox(height: 14),
      Text('GÜN', style: Yazi.etiket),
      _satir('Günlük "yeter" çizgisi', gs == 0 ? 'Kapalı' : '${ikiHane(gs ~/ 60)}:${ikiHane(gs % 60)} sonrası "bugünlük yeter" der',
          onTap: () async {
            final t = await showTimePicker(context: c, initialTime: TimeOfDay(hour: gs == 0 ? 18 : gs ~/ 60, minute: gs % 60));
            if (t != null) { o.ayar.gunSonu = t.hour * 60 + t.minute; await o.ayarDegisti(); yenile(() {}); }
          },
          sag: gs == 0 ? null : TextButton(onPressed: () { o.ayar.gunSonu = 0; o.ayarDegisti(); yenile(() {}); },
              child: Text('Kapat', style: Yazi.kucuk))),
      const SizedBox(height: 8),
      Text('ALIŞKANLIK BAĞLAMA', style: Yazi.etiket),
      const SizedBox(height: 6),
      Text('Var olan bir alışkanlığın ardına bağla: "Kahvemi koyduktan sonra" odaklanırım.', style: Yazi.kucuk),
      TextField(controller: baglanti, style: Yazi.govde, decoration: const InputDecoration(hintText: 'Kahvemi koyduktan sonra'),
          onChanged: (v) { o.ayar.baglanti = v.trim(); o.ayarDegisti(); }),
    ]);
  }));
}
