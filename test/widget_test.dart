import 'package:flutter_test/flutter_test.dart';
import 'package:ma_odak/odak.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('Dört Bin Hafta: aynı anda en çok üç iş', () {
    final o = Odak();
    expect(o.isEkle('Bir'), isTrue);
    expect(o.isEkle('İki'), isTrue);
    expect(o.isEkle('Üç'), isTrue);
    expect(o.isEkle('Dört'), isFalse); // dördüncüsü "Sonra"ya gider
    expect(o.simdiler.length, 3);
    expect(o.sonralar.single.metin, 'Dört');
    expect(o.seciliIs, o.simdiler.first.id); // ilk iş kendiliğinden seçilir
  });

  test('İki dakika kuralı ve iki kez kaçırmama', () {
    final o = Odak()..yontem = Yontem.ikiDakika;
    expect(o.odakSuresi, const Duration(minutes: 2));
    o.gunluk[gunAnahtari(DateTime.now().subtract(const Duration(days: 2)))] = 25;
    expect(o.ikinciKacirma, isTrue); // dün ve bugün odak yok
  });
}
