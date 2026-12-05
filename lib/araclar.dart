// Araçlar: kronometre (turlarla) ve zamanlayıcı. Odak oturumundan bağımsızdır.
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'sistem.dart';
import 'tema.dart';

class Araclar extends StatefulWidget {
  const Araclar({super.key});
  @override
  State<Araclar> createState() => _AraclarState();
}

class _AraclarState extends State<Araclar> {
  int _sekme = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: Renk.sumi, surfaceTintColor: Colors.transparent, foregroundColor: Renk.kul,
            title: Row(children: [
              for (final (i, ad) in [(0, 'KRONOMETRE'), (1, 'ZAMANLAYICI')])
                Padding(padding: const EdgeInsets.only(right: 22), child: InkWell(onTap: () => setState(() => _sekme = i),
                    child: Text(ad, style: Yazi.etiket.copyWith(color: _sekme == i ? Renk.washi : Renk.kul)))),
            ])),
        body: SafeArea(child: IndexedStack(index: _sekme, children: const [_Kronometre(), _Zamanlayici()])),
      );
}

// ---------- Kronometre ----------
class _Kronometre extends StatefulWidget {
  const _Kronometre();
  @override
  State<_Kronometre> createState() => _KronometreState();
}

class _KronometreState extends State<_Kronometre> {
  final _sw = Stopwatch();
  final _turlar = <Duration>[];
  Timer? _t;
  @override
  void dispose() { _t?.cancel(); super.dispose(); }
  void _basDur() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_sw.isRunning) { _sw.stop(); _t?.cancel(); }
      else { _sw.start(); _t = Timer.periodic(const Duration(milliseconds: 50), (_) => setState(() {})); }
    });
  }

  String _yaz(Duration d) => '${sureYaz(d)},${ikiHane(d.inMilliseconds % 1000 ~/ 10)}';

  @override
  Widget build(BuildContext context) => Column(children: [
        const Spacer(),
        Text(_yaz(_sw.elapsed), style: Yazi.dev.copyWith(fontSize: 60)),
        const SizedBox(height: 30),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SadeDugme(_sw.isRunning ? 'Tur' : 'Sıfırla', renk: Renk.kul, onTap: () => setState(() {
                if (_sw.isRunning) { _turlar.insert(0, _sw.elapsed); } else { _sw.reset(); _turlar.clear(); }
              })),
          const SizedBox(width: 30),
          SadeDugme(_sw.isRunning ? 'Durdur' : 'Başlat', onTap: _basDur, renk: _sw.isRunning ? Renk.shu : Renk.washi),
        ]),
        const SizedBox(height: 16),
        Expanded(flex: 2, child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          itemCount: _turlar.length,
          itemBuilder: (_, i) {
            final tur = _turlar[i] - (i + 1 < _turlar.length ? _turlar[i + 1] : Duration.zero);
            return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
              Text('Tur ${_turlar.length - i}', style: Yazi.kucuk),
              const Spacer(),
              Text(_yaz(tur), style: Yazi.govde.copyWith(fontFeatures: Yazi.dev.fontFeatures)),
            ]));
          },
        )),
      ]);
}

// ---------- Zamanlayıcı ----------
class _Zamanlayici extends StatefulWidget {
  const _Zamanlayici();
  @override
  State<_Zamanlayici> createState() => _ZamanlayiciState();
}

class _ZamanlayiciState extends State<_Zamanlayici> {
  int _dk = 10;
  DateTime? _bitis;
  Timer? _t;
  @override
  void dispose() { _t?.cancel(); super.dispose(); }

  Duration get _kalan => _bitis == null ? Duration(minutes: _dk) : (_bitis!.difference(DateTime.now()).isNegative ? Duration.zero : _bitis!.difference(DateTime.now()));

  void _baslat() {
    _bitis = DateTime.now().add(Duration(minutes: _dk));
    Sistem.sonuZamanla(_bitis!, 'Süre doldu', '$_dk dakikalık zamanlayıcı bitti.');
    _t = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_kalan == Duration.zero) { _t?.cancel(); HapticFeedback.heavyImpact(); }
      setState(() {});
    });
    setState(() {});
  }

  void _iptal() { _t?.cancel(); _bitis = null; Sistem.temizle(); setState(() {}); }

  @override
  Widget build(BuildContext context) => Column(children: [
        const Spacer(),
        Text(sureYaz(_kalan), style: Yazi.dev.copyWith(color: _bitis != null && _kalan == Duration.zero ? Renk.shu : Renk.washi)),
        const SizedBox(height: 26),
        if (_bitis == null)
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            for (final d in [1, 3, 5, 10, 15, 20, 30, 45, 60])
              ChoiceChip(label: Text('$d'), selected: _dk == d, showCheckmark: false,
                  labelStyle: Yazi.govde.copyWith(color: _dk == d ? Renk.sumi : Renk.washi),
                  selectedColor: Renk.washi, backgroundColor: Renk.sumi, side: const BorderSide(color: Renk.cizgi),
                  onSelected: (_) => setState(() => _dk = d)),
          ]),
        const SizedBox(height: 26),
        SadeDugme(_bitis == null ? 'Başlat' : 'İptal', onTap: _bitis == null ? _baslat : _iptal, renk: _bitis == null ? Renk.washi : Renk.kul),
        const Spacer(flex: 2),
      ]);
}
