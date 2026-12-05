// Ensō (円相): tek fırça darbesiyle çizilen açık daire. Oturum ilerledikçe daire çizilir.
// Fırça, kalınlığı boyunca dizilmiş ince "kıl" çizgilerinden oluşur: başta dolgun mürekkep,
// sonda kuru fırça (kasure) etkisiyle kılların bir kısmı kopar. Rastgelelik tohumlu olduğundan
// aynı oturumda daire titremez; her oturum kendine özgü bir ensō çizer (ichigo ichie).
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'tema.dart';

class Enso extends StatelessWidget {
  const Enso({super.key, required this.ilerleme, this.renk = Renk.washi, this.tohum = 7, this.boyut = 280, this.child});
  final double ilerleme; // 0..1
  final Color renk;
  final int tohum;
  final double boyut;
  final Widget? child;
  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: boyut,
        child: CustomPaint(painter: _EnsoBoya(ilerleme.clamp(0, 1), renk, tohum), child: Center(child: child)),
      );
}

class _EnsoBoya extends CustomPainter {
  _EnsoBoya(this.p, this.renk, this.tohum);
  final double p;
  final Color renk;
  final int tohum;

  static const kil = 16;             // fırça kılı sayısı
  static const tamYay = 2 * pi * .93; // ensō kapanmaz: küçük bir boşluk kalır
  static const baslangic = -pi * .62; // sol üstten başlar, saat yönünde döner

  @override
  void paint(Canvas c, Size s) {
    final mrk = s.center(Offset.zero), r = s.width * .42, kalin = s.width * .055;
    final rnd = Random(tohum);
    // Dairenin hafif düzensizliği: el çizimi gibi yarıçap dalgalanır
    final dalga = List.generate(4, (_) => (rnd.nextDouble() * 2 - 1) * r * .012);
    final faz = List.generate(4, (_) => rnd.nextDouble() * 2 * pi);
    double yaricap(double a) => r + dalga[0] * sin(a * 2 + faz[0]) + dalga[1] * sin(a * 3 + faz[1]) + dalga[2] * sin(a * 5 + faz[2]);
    // Kalınlık: başta basılan fırça dolgun, ortada sabit, sonda incelir
    double genislik(double t) => kalin * (t < .06 ? .55 + 7.5 * t : 1.0) * (t > .7 ? max(.18, 1 - (t - .7) * 2.4) : 1.0);

    // Hayalet daire: tamamlanacak yolu çok soluk gösterir
    _ciz(c, mrk, yaricap, genislik, 1, renk.withValues(alpha: .06), Random(tohum), kuru: false);
    if (p > 0) _ciz(c, mrk, yaricap, genislik, p, renk, Random(tohum + 1), kuru: true);
  }

  void _ciz(Canvas c, Offset m, double Function(double) yr, double Function(double) gn, double kadar, Color renk, Random rnd, {required bool kuru}) {
    final adim = max(2, (180 * kadar).round());
    final kilOfset = List.generate(kil, (i) => (i / (kil - 1)) - .5 + (rnd.nextDouble() - .5) * .04);
    final kilAlfa = List.generate(kil, (_) => .55 + rnd.nextDouble() * .45);
    // Kuru fırça: her kıl, sonlara doğru rastgele bir noktada kopar
    final kopma = List.generate(kil, (i) => .72 + rnd.nextDouble() * .3 - (i == 0 || i == kil - 1 ? .15 : 0));
    for (var k = 0; k < kil; k++) {
      final yol = Path();
      var basladi = false;
      for (var i = 0; i <= adim; i++) {
        final t = kadar * i / adim; // tüm dairedeki konum (0..1)
        if (kuru && t > kopma[k] && _gurultu(k, (t * 360).floor()) < .55) { basladi = false; continue; }
        final a = _EnsoBoya.baslangic + tamYay * t;
        final rr = yr(a) + kilOfset[k] * gn(t);
        final nokta = m + Offset(cos(a) * rr, sin(a) * rr);
        basladi ? yol.lineTo(nokta.dx, nokta.dy) : yol.moveTo(nokta.dx, nokta.dy);
        basladi = true;
      }
      c.drawPath(yol, Paint()
        ..color = renk.withValues(alpha: renk.a * kilAlfa[k])
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = max(.8, gn(kadar * .5) / kil * 1.9));
    }
  }

  // Konuma bağlı sabit rastgelelik: daire büyürken kopuk kıllar yer değiştirmez
  double _gurultu(int k, int i) {
    var x = (k * 73856093) ^ (i * 19349663) ^ (tohum * 83492791);
    x = (x ^ (x >> 13)) * 1274126177;
    return ((x ^ (x >> 16)) & 0xFFFF) / 0xFFFF;
  }

  @override
  bool shouldRepaint(_EnsoBoya o) => o.p != p || o.renk != renk || o.tohum != tohum;
}
