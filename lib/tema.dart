// Görsel dil: Japon sadeliği (kanso) ve boşluk (ma).
// Sumi mürekkebi siyahı zemin, washi kâğıdı beyazı yazı, tek vurgu rengi: shu (朱, mühür kırmızısı).
// Rakamlar ince ve eşit genişlikte; ekranda bir anda tek bir şey öne çıkar.
import 'package:material_ui/material_ui.dart';

class Renk {
  static const sumi = Color(0xFF0F0F0E);      // zemin
  static const sumiAcik = Color(0xFF1A1A18);  // kart ve sayfa zemini
  static const washi = Color(0xFFECE7DC);     // ana yazı, mürekkep çizgisi
  static const kul = Color(0xFF8C877D);       // ikincil yazı (kül)
  static const cizgi = Color(0xFF2A2926);     // ince ayraçlar
  static const shu = Color(0xFFC8432B);       // vurgu: mühür, çalışan oturum
  static const matcha = Color(0xFF8FA37A);    // mola (yeşil çay)
}

const _rakam = [FontFeature.tabularFigures()];

class Yazi {
  static const dev = TextStyle(fontSize: 72, fontWeight: FontWeight.w200, color: Renk.washi, letterSpacing: 2, fontFeatures: _rakam, height: 1);
  static const buyuk = TextStyle(fontSize: 22, fontWeight: FontWeight.w300, color: Renk.washi, letterSpacing: .5);
  static const govde = TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Renk.washi, height: 1.4);
  static const kucuk = TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: Renk.kul, letterSpacing: .6);
  static const etiket = TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Renk.kul, letterSpacing: 2.4);
}

ThemeData maTema() => ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Renk.sumi,
      colorScheme: const ColorScheme.dark(primary: Renk.washi, secondary: Renk.shu, surface: Renk.sumiAcik, onSurface: Renk.washi),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      dividerColor: Renk.cizgi,
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Renk.sumiAcik, showDragHandle: true, dragHandleColor: Renk.cizgi),
      sliderTheme: const SliderThemeData(activeTrackColor: Renk.washi, inactiveTrackColor: Renk.cizgi, thumbColor: Renk.washi, trackHeight: 1.5, overlayShape: RoundSliderOverlayShape(overlayRadius: 14)),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Renk.sumi : Renk.kul),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Renk.washi : Renk.cizgi),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: UnderlineInputBorder(borderSide: BorderSide(color: Renk.cizgi)),
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Renk.cizgi)),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Renk.washi)),
        hintStyle: TextStyle(color: Renk.kul),
      ),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: Renk.shu),
    );

/// Küçük mühür (hanko): kırmızı kare içinde 間
class Hanko extends StatelessWidget {
  const Hanko({super.key, this.boyut = 26});
  final double boyut;
  @override
  Widget build(BuildContext context) => Container(
        width: boyut, height: boyut,
        decoration: BoxDecoration(color: Renk.shu, borderRadius: BorderRadius.circular(boyut * .12)),
        alignment: Alignment.center,
        child: Text('間', style: TextStyle(color: Renk.washi, fontSize: boyut * .62, height: 1, fontWeight: FontWeight.w500)),
      );
}

/// Sade metin düğmesi (çerçevesiz, büyük dokunma alanı)
class SadeDugme extends StatelessWidget {
  const SadeDugme(this.yazi, {super.key, required this.onTap, this.renk = Renk.washi});
  final String yazi;
  final VoidCallback onTap;
  final Color renk;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Text(yazi, style: Yazi.govde.copyWith(color: renk, letterSpacing: 1))),
      );
}

String ikiHane(int n) => n.toString().padLeft(2, '0');
String sureYaz(Duration d) {
  final s = d.inSeconds.abs();
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sn = s % 60;
  return h > 0 ? '$h:${ikiHane(m)}:${ikiHane(sn)}' : '${ikiHane(m)}:${ikiHane(sn)}';
}
