// Masa modu: telefon masada yatay durur; büyük saat, altında süren oturumun küçük ensō'su.
// Ekran açık kalır ve kilit ekranının üstünde görünür (şarjdayken masa saati gibi).
// OLED ekran izi kalmasın diye içerik dakikada bir birkaç piksel kayar. Dokununca denetimler 4 sn görünür;
// çift dokunuş ekranı karartır (gece).
import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'enso.dart';
import 'odak.dart';
import 'tema.dart';

class MasaModu extends StatefulWidget {
  const MasaModu(this.o, {super.key});
  final Odak o;
  @override
  State<MasaModu> createState() => _MasaModuState();
}

class _MasaModuState extends State<MasaModu> {
  Timer? _saat, _gizle;
  Offset _kayma = Offset.zero;
  bool _denetim = false, _karanlik = false;
  final _r = Random();

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    widget.o.masaModu(true);
    _saat = Timer.periodic(const Duration(seconds: 1), (t) {
      if (t.tick % 60 == 0) _kayma = Offset(_r.nextDouble() * 24 - 12, _r.nextDouble() * 16 - 8);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _saat?.cancel(); _gizle?.cancel();
    widget.o.masaModu(false);
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _goster() {
    setState(() => _denetim = true);
    _gizle?.cancel();
    _gizle = Timer(const Duration(seconds: 4), () { if (mounted) setState(() => _denetim = false); });
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.o, n = DateTime.now(), h = MediaQuery.sizeOf(context).height;
    final aktif = o.evre != Evre.hazir;
    const gunler = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goster,
        onDoubleTap: () => setState(() => _karanlik = !_karanlik),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 600),
          opacity: _karanlik ? .35 : 1,
          child: Stack(children: [
            Center(child: Transform.translate(offset: _kayma, child: Row(mainAxisSize: MainAxisSize.min, children: [
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${ikiHane(n.hour)}:${ikiHane(n.minute)}',
                    style: Yazi.dev.copyWith(fontSize: h * .38, fontWeight: FontWeight.w100, letterSpacing: 4)),
                Padding(padding: const EdgeInsets.only(left: 8),
                    child: Text('${gunler[n.weekday - 1]} · ${n.day}'.toUpperCase(), style: Yazi.etiket)),
              ]),
              if (aktif) ...[
                SizedBox(width: h * .12),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Enso(ilerleme: o.ilerleme, tohum: o.tohum, boyut: h * .36, renk: o.molada ? Renk.matcha : Renk.washi,
                      child: Text(sureYaz(o.gosterilen), style: Yazi.buyuk.copyWith(fontSize: h * .05))),
                  const SizedBox(height: 10),
                  Text(o.odakta ? (o.isim?.metin ?? 'ODAK').toUpperCase() : 'MOLA', style: Yazi.etiket.copyWith(
                      color: o.odakta ? Renk.shu : Renk.matcha)),
                ]),
              ],
            ]))),
            if (_denetim)
              Positioned(top: 12, right: 12, child: Row(children: [
                if (aktif) IconButton(icon: Icon(o.calisiyor ? Icons.pause : Icons.play_arrow, color: Renk.kul),
                    onPressed: () { o.calisiyor ? o.duraklat() : o.basla(); _goster(); }),
                IconButton(icon: const Icon(Icons.close, color: Renk.kul), onPressed: () => Navigator.pop(context)),
              ])),
            if (_denetim)
              Positioned(bottom: 14, left: 0, right: 0,
                  child: Text('Çift dokun: karart', textAlign: TextAlign.center, style: Yazi.kucuk.copyWith(fontSize: 11))),
          ]),
        ),
      ),
    );
  }
}
