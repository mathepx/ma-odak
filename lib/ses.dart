// Odak sesleri: dosya ya da lisans gerektirmeyen, cihazda üretilen gürültüler (seijaku 静寂 — dinginlik).
// Her ses bir kez 24 saniyelik WAV olarak üretilir; sonu başına yumuşakça bindirildiği için döngüde ek yeri duyulmaz.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:just_audio/just_audio.dart';

enum Ses {
  beyaz('Beyaz', 'Tüm frekanslar eşit; çevredeki konuşmaları örter'),
  pembe('Pembe', 'Daha yumuşak; uzun çalışmalar için'),
  kahverengi('Kahverengi', 'Derin ve uğultulu; şelale gibi'),
  yagmur('Yağmur', 'Çatıya düşen yağmur damlaları');

  const Ses(this.ad, this.aciklama);
  final String ad, aciklama;
}

class SesCalar {
  late final _oynatici = AudioPlayer(); // ilk çalışta oluşturulur (açılış hızlı kalır)
  Ses? caliyor;
  double ses = .6;

  Future<void> cal(Ses s) async {
    final dosya = await _dosya(s);
    await _oynatici.setFilePath(dosya.path);
    await _oynatici.setLoopMode(LoopMode.one);
    await _oynatici.setVolume(ses);
    caliyor = s;
    _oynatici.play(); // play() çalma bitene kadar beklediğinden await edilmez
  }

  Future<void> durdur() async { if (caliyor == null) return; caliyor = null; await _oynatici.stop(); }
  Future<void> sesAyarla(double v) async { ses = v; await _oynatici.setVolume(v); }

  static const _hz = 22050, _sn = 24, _bindirme = _hz; // 1 sn bindirme
  Future<File> _dosya(Ses s) async {
    final f = File('${Directory.systemTemp.path}/ma_${s.name}_v1.wav');
    if (await f.exists()) return f;
    await f.writeAsBytes(_wav(_uret(s, _hz * _sn + _bindirme)), flush: true);
    return f;
  }

  // Örnekleri üretir ve sonundaki bindirme bölümünü başına karıştırır (kesintisiz döngü)
  Float64List _uret(Ses s, int n) {
    final r = Random(11), x = Float64List(n);
    double b0 = 0, b1 = 0, b2 = 0, b3 = 0, b4 = 0, b5 = 0, b6 = 0, kahve = 0, alcak = 0;
    for (var i = 0; i < n; i++) {
      final w = r.nextDouble() * 2 - 1;
      switch (s) {
        case Ses.beyaz:
          x[i] = w * .5;
        case Ses.pembe: // Paul Kellet süzgeci
          b0 = .99886 * b0 + w * .0555179; b1 = .99332 * b1 + w * .0750759; b2 = .96900 * b2 + w * .1538520;
          b3 = .86650 * b3 + w * .3104856; b4 = .55000 * b4 + w * .5329522; b5 = -.7616 * b5 - w * .0168980;
          x[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * .5362) * .11; b6 = w * .115926;
        case Ses.kahverengi: // tümlevli (sızdıran) beyaz gürültü
          kahve = (kahve + .02 * w) / 1.02; x[i] = kahve * 3.2;
        case Ses.yagmur: // alçak geçiren hışırtı + rastgele damlalar
          alcak += .08 * (w - alcak);
          x[i] = alcak * .55;
      }
    }
    if (s == Ses.yagmur) { // damlalar: kısa, sönümlenen tıkırtılar
      for (var d = 0; d < n ~/ 180; d++) {
        final bas = r.nextInt(n), boy = 120 + r.nextInt(500), guc = .05 + r.nextDouble() * .2;
        for (var j = 0; j < boy && bas + j < n; j++) { x[bas + j] += (r.nextDouble() * 2 - 1) * guc * exp(-j / (boy / 5)); }
      }
    }
    final m = n - _bindirme, cikti = Float64List(m);
    for (var i = 0; i < m; i++) {
      cikti[i] = i < _bindirme ? x[i] * (i / _bindirme) + x[m + i] * (1 - i / _bindirme) : x[i];
    }
    return cikti;
  }

  Uint8List _wav(Float64List x) {
    final veri = ByteData(44 + x.length * 2);
    void yaz(int o, String s) { for (var i = 0; i < 4; i++) { veri.setUint8(o + i, s.codeUnitAt(i)); } }
    yaz(0, 'RIFF'); veri.setUint32(4, 36 + x.length * 2, Endian.little); yaz(8, 'WAVE'); yaz(12, 'fmt ');
    veri.setUint32(16, 16, Endian.little); veri.setUint16(20, 1, Endian.little); veri.setUint16(22, 1, Endian.little);
    veri.setUint32(24, _hz, Endian.little); veri.setUint32(28, _hz * 2, Endian.little); veri.setUint16(32, 2, Endian.little);
    veri.setUint16(34, 16, Endian.little); yaz(36, 'data'); veri.setUint32(40, x.length * 2, Endian.little);
    for (var i = 0; i < x.length; i++) { veri.setInt16(44 + i * 2, (x[i].clamp(-1.0, 1.0) * 32000).round(), Endian.little); }
    return veri.buffer.asUint8List();
  }
}
