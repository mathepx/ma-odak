# Ma (間) — odak için sade bir alan

Ders çalışırken ya da işe odaklanırken masada duran, Japon sadeliğinde bir odak saati. Geleneksel odak yöntemlerini
(Pomodoro, Akış, derin çalışma) bugünün telefonuna taşır; *Dört Bin Hafta* ve *Atomic Habits* yaklaşımlarından
esinlenir. İlk hedef Android; aynı Flutter koduyla sonra iOS, macOS ve Windows.

## İlkeler

| İlke | Uygulamada |
|---|---|
| **Ma (間)** — anlamlı boşluk | Ekranda bir anda tek şey: süre, tek iş, tek düğme. Mola da işin parçası. |
| **Ensō (円相)** — tek fırça darbesiyle daire | Süre, kendini çizen mürekkep dairesi; her oturumun ensō'su farklı (ichigo ichie). |
| **Kanso (簡素)** — sadelik | Sumi siyahı, washi beyazı, tek vurgu: shu kırmızısı. Oturum sırasında menü yok. |
| **Seijaku (静寂)** — dinginlik | Odakta Rahatsız Etme; cihazda üretilen beyaz/pembe/kahverengi gürültü ve yağmur. |
| **Kaizen (改善)** — küçük, sürekli | İki dakika kuralı, alışkanlık bağlama, iki kez üst üste kaçırmama. |
| **Dört Bin Hafta** | Aynı anda en çok 3 iş, günlük "yeter" çizgisi, zincir suçluluğu yok. |

## Yöntemler

- **Pomodoro:** 25 dk odak, 5 dk mola, 4 turda bir 15 dk (ayarlanabilir)
- **Akış (Flowtime):** süre sınırı yok; bitirince odağın beşte biri kadar mola
- **Derin çalışma:** 90 dk odak, 20 dk mola
- **İki dakika:** yalnızca başla; sonunda bırak ya da Pomodoro olarak sürdür

## Android'e özgü

- Kilit ekranında geri sayan süre bildirimi; ekran kilitliyken de zamanında oturum sonu uyarısı
- **Masa modu:** yatay, siyah ekran, büyük saat ve oturumun ensō'su; ekran açık kalır, kilit ekranının üstünde görünür,
  ekran izi kalmaması için içerik dakikada bir kayar; çift dokunuş karartır
- Odakta Rahatsız Etme'yi açıp molada kapatma (kullanıcı izin verirse; yalnızca uygulamanın açtığı kapatılır)

## Dosyalar

- `lib/main.dart` — ana ekran (ensō, süre, tek iş, tek düğme)
- `lib/odak.dart` — durum: yöntemler, oturum akışı, işler, ayarlar, günlük kayıt (shared_preferences)
- `lib/enso.dart` — fırça kıllarından oluşan, kuru fırça izli ensō çizimi
- `lib/ses.dart` — cihazda üretilen döngüsel gürültüler (WAV; dosya ve lisans yok)
- `lib/sistem.dart` — bildirimler, zamanlanmış uyarı, Rahatsız Etme ve kilit ekranı (kanal `ma/sistem`)
- `lib/masa.dart`, `lib/araclar.dart`, `lib/sayfalar.dart` — masa modu; kronometre ve zamanlayıcı; alt sayfalar
- `android/app/src/main/kotlin/.../MainActivity.kt` — Rahatsız Etme ve kilit ekranı üstünde gösterme

## Geliştirme

Araçlar `~/development` altında (Flutter, JDK 17, Android SDK).

```bash
export PATH=~/development/flutter/bin:$PATH JAVA_HOME=~/development/jdk/Contents/Home ANDROID_HOME=~/development/android-sdk
flutter run          # USB ile bağlı telefonda çalıştırır
flutter test && flutter analyze
```

## Yol haritası

1. ✅ Çekirdek: yöntemler, ensō, işler, masa modu, sesler, kronometre ve zamanlayıcı, kilit ekranı bildirimi
2. Canlı duvar kâğıdı (ensō ana ekranda), ekran koruyucu (şarjda masa saati), ana ekran widget'ı
3. Alarm
4. Haftalık gözden geçirme, haftalarla hayat görünümü, kimlik ("her gün çalışan biriyim")
5. iOS (Live Activity, StandBy, AlarmKit), macOS, Windows
