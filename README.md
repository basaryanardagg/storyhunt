# StoryHunt — Guess the Story

**StoryHunt**, popüler video oyunlarının otomatik sansürlenmiş hikâye özetlerinden hangi oyun olduğunu tahmin etmeye dayanan, Flutter ve Firebase ile geliştirilmiş aşamalı bir mobil tahmin oyunudur.

## Öne Çıkan Özellikler

- **Aşamalı Oyun & Akıllı Sansürleme:** Oyun hikâyelerindeki özel isimler, seri adları ve ipucu kelimeler `SansurServisi` ile otomatik olarak gizlenir ve özel sansür etiketleriyle (`[?]`) sunulur.
- **Esnek Tahmin Motoru:** Levenshtein benzerlik hesaplaması, Türkçe karakter normalizasyonu, `"The "` / alt başlık esnekliği ve Roma–Arap rakamı (`III` ↔ `3`, `V` ↔ `5`) eşleştirmesi.
- **İpucu & Coin Ekonomisi:**
  - 2 kademeli ipucu sistemi: maskeli oyun adı kalıbı ve bulanıklaştırılmış kapak görseli.
  - Her gün `00:00`'dan sonra alınabilen günlük ücretsiz Coin bonusu (canlı geri sayım sayaçlı) ve Coin ile puan kaybetmeden ipucu açma.
  - Hatasız art arda çözümlerde seri (streak) bonusu.
- **Kimlik Doğrulama & Güvenlik:**
  - Kullanıcı adı/e-posta + şifre ile giriş, **Google ile giriş** ve gerçek **e-posta doğrulamalı kayıt** (Gmail, Hotmail vb.).
  - Hatalı giriş denemelerinde otomatik geçici kilitleme (brute-force koruması).
  - Admin yetki kontrolleri ve kullanıcı talebiyle kalıcı **Hesabı Sil** özelliği.
- **Sosyal & Profil Özellikleri:**
  - **Liderlik Tablosu:** İlk 3 oyuncu için podyum görünümü ve ilk 3 dışındaki oyuncular için altta sabit sıralama çubuğu.
  - **Profil & Aylık Aktiflik Takvimi:** GitHub tarzı ay/yıl seçicili günlük çözüm aktifliği ızgarası ve telefon galerisinden profil fotoğrafı yükleme.
  - **Oyuncu ID (`SH-XXXXXX`) & Arkadaşlık Sistemi:** ID ile arkadaşlık isteği gönderme, kabul/reddetme ve arkadaş profili görüntüleme.
  - **Puanlarım:** Çözülen oyunların üzerine tıklayarak sansürsüz tam hikâyesini okuma.
- **Tasarım & Erişilebilirlik:** StoryHunt renk paletine uygun **Açık / Karanlık Mod** ve **Türkçe / İngilizce** dil desteği.

## Mimari & Klasör Yapısı

```text
lib/
├── main.dart                  # Uygulama giriş noktası ve tema/dil dinleyicisi
├── models/                    # Veri modelleri (Kullanici, Oyun)
├── services/                  # Firebase CRUD & Auth (Depo), SansurServisi, WikiServisi
├── screens/                   # Splash, Giriş, Kayıt, Ana Menü, Aşamalar, Oyna, Puanlarım, Liderlik, Profil, Yönetim
├── theme/                     # AppTheme (Açık/Koyu tema) ve AppSettings
└── widgets/                   # Yeniden kullanılabilir bileşenler (GradientHeader, AppCard, UserAvatar, CoinCuzdanSheet vb.)
```

## Kullanılan Teknolojiler

- **Flutter & Dart** (Material 3)
- **Firebase Authentication** (Email/Password + Email Verification + Google Sign-In)
- **Cloud Firestore** (Transaction & Batch tabanlı kalıcı veri yönetimi)
- **SharedPreferences** (Tema ve dil tercihleri)
- **Google Fonts & Image Picker**

## Kurulum

Hassas Firebase yapılandırma dosyaları güvenlik nedeniyle repoya dahil edilmemiştir (`.gitignore` ile hariç tutulmuştur). Projeyi kendi ortamınızda çalıştırmak için:

1. Bağımlılıkları yükleyin:
   ```bash
   flutter pub get
   ```
2. Kendi Firebase projenizi bağlayın:
   ```bash
   flutterfire configure
   ```
   Bu komut `lib/firebase_options.dart` ve `android/app/google-services.json` dosyalarını yerel olarak oluşturacaktır.
3. Uygulamayı başlatın:
   ```bash
   flutter run
   ```

## Güvenlik Mimarisi

- **Firestore Security Rules ([firestore.rules](firestore.rules)):**
  - E-posta adresleri Firestore kullanıcı belgelerinde tutulmaz; yalnızca Firebase Auth içinde gizli kalır.
  - Normal kullanıcılar yalnızca kendi belgelerini güncelleyebilir ve silebilir (`admin`, `kullaniciAdi`, `arkadasKodu` alanları kilitlidir).
  - Güncelleme kurallarında `email_verified` kontrolü ile puan/coin/çözülen oyun artış sınırları uygulanır.
  - Oyun koleksiyonu (`oyunlar`) üzerinde yazma yetkisi yalnızca yöneticilere (`esAdmin()`) aittir; ayrıca servis katmanında da admin yetkisi doğrulanır.
- **Üretim Yol Haritası:** Proje ücretsiz Firebase Spark planı için geliştirilmiştir. Ticari yayın (Google Play / App Store) aşamasında puan/coin mutasyonlarının Firebase Cloud Functions (Blaze) üzerine taşınması planlanmaktadır.

## Testler & CI

```bash
flutter analyze
flutter test
```

Her `main` push ve pull request'inde GitHub Actions (`.github/workflows/ci.yml`) otomatik olarak `flutter analyze` ve `flutter test` kontrollerini çalıştırır.

## Lisans ve Kaynak Bildirimi

- Bu proje [MIT Lisansı](LICENSE) ile lisanslanmıştır.
- Oyun özetleri **Vikipedi** kaynaklıdır ve **CC BY-SA 4.0** lisansı kapsamında kullanılmaktadır.
