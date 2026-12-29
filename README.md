# StoryHunt — Guess the Story

[![Flutter CI](https://github.com/basaryanardagg/storyhunt/actions/workflows/ci.yml/badge.svg)](https://github.com/basaryanardagg/storyhunt/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)

**[English](#english) | [Türkçe](#türkçe)**

---

## English

**StoryHunt** is a progressive mobile guessing game built with Flutter and Firebase where players identify popular video games from automatically censored plot summaries.

### Key Features

- **Progressive Stages & Smart Censoring:** Proper nouns, game titles, and clue words are automatically detected and redacted by `SansurServisi` into StoryHunt-themed `[?]` badges.
- **Flexible Guess Engine:** Levenshtein similarity scoring, Turkish character normalization, optional `"The "` / subtitle matching, and Roman–Arabic numeral equivalence (`III` ↔ `3`, `V` ↔ `5`).
- **Hints, Streaks & Coin Economy:**
  - Two-tier hint system: masked title pattern (`W______ 3`) and blurred cover art preview.
  - Daily free Coin claim resetting at `00:00` with a live countdown timer; spend Coins to unlock hints without losing score.
  - Streak bonus for consecutive error-free solves.
- **Authentication & Security:**
  - Username/email + password login, **Google Sign-In**, and real **email-verified registration** (Gmail, Hotmail, Outlook, etc.).
  - Automatic temporary lockout after repeated failed login attempts (brute-force protection).
  - Admin role checks and permanent **Delete Account** support.
- **Social & Profile:**
  - **Leaderboard:** Top-3 podium view plus a pinned rank footer for players outside the top 3.
  - **Profile & Monthly Activity Heatmap:** GitHub-style daily solved-games calendar with month/year picker and gallery profile photo upload.
  - **Player ID (`SH-XXXXXX`) & Friends:** Send/accept/decline friend requests by ID and inspect friends' profiles.
  - **My Scores:** Tap any solved game to read its full uncensored story.
- **UI & Localization:** Custom StoryHunt **Light / Dark Mode** palette and full **English / Turkish** localization.

### Architecture & Folder Structure

```text
lib/
├── main.dart                  # App entry point and theme/locale listeners
├── models/                    # Data models (Kullanici, Oyun)
├── services/                  # Firebase Auth/Firestore (Depo), SansurServisi, WikiServisi
├── screens/                   # Splash, Login, Register, Main Menu, Stages, Play, Scores, Leaderboard, Profile, Admin
├── theme/                     # AppTheme (Light/Dark) and AppSettings
└── widgets/                   # Reusable UI components (GradientHeader, AppCard, UserAvatar, CoinCuzdanSheet, etc.)
test/
└── storyhunt_test.dart        # Unit tests for censoring, models, and security invariants
```

### Tech Stack

- **Flutter & Dart** (Material 3)
- **Firebase Authentication** (Email/Password + Email Verification + Google Sign-In)
- **Cloud Firestore** (Transaction & batch-based persistence)
- **SharedPreferences**, **Google Fonts**, **Image Picker**

### Security Architecture

- **Document/Row-Level Security ([firestore.rules](firestore.rules)):**
  - Unauthenticated access is completely blocked (`request.auth != null`).
  - Email addresses are never stored in Firestore user documents—they remain private inside Firebase Auth.
  - Users can only create, update, and delete their own `users/{uid}` document; `admin`, `kullaniciAdi`, and `arkadasKodu` are immutable.
  - Updates enforce `email_verified` and strict per-operation bounds on `puan`, `coin`, and `cozulenOyunlar`.
  - Write access to `oyunlar` is restricted to admins both in Firestore rules (`esAdmin()`) and in the service layer.
- **Release Hardening & Dependency Audits:**
  - Android release builds enable R8/ProGuard shrinking and obfuscation (`isMinifyEnabled = true`, `isShrinkResources = true`, `proguard-rules.pro`).
  - Recommended obfuscated release build:
    ```bash
    flutter build appbundle --release --obfuscate --split-debug-info=build/debug-info
    ```
  - Automated weekly security & dependency checks via **GitHub Dependabot** (`.github/dependabot.yml`).
- **Production Roadmap:** Built on the free Firebase Spark plan. For commercial store release, score/coin mutations are designed to migrate cleanly to Firebase Cloud Functions (Blaze).

### Setup

Sensitive Firebase configuration files are excluded via `.gitignore`. To run locally:

1. Install dependencies:
   ```bash
   flutter pub get
   ```
2. Configure your own Firebase project:
   ```bash
   flutterfire configure
   ```
   This generates `lib/firebase_options.dart` and `android/app/google-services.json` locally.
3. Run the app:
   ```bash
   flutter run
   ```

### Testing & CI

```bash
flutter analyze
flutter test
```

GitHub Actions (`.github/workflows/ci.yml`) automatically runs `flutter analyze` and `flutter test` on every push and pull request to `main`.

### License & Attribution

- Licensed under the [MIT License](LICENSE).
- Game plot summaries are sourced from **Wikipedia** under **CC BY-SA 4.0**.

---

## Türkçe

**StoryHunt**, popüler video oyunlarının otomatik sansürlenmiş hikâye özetlerinden hangi oyun olduğunu tahmin etmeye dayanan, Flutter ve Firebase ile geliştirilmiş aşamalı bir mobil tahmin oyunudur.

### Öne Çıkan Özellikler

- **Aşamalı Oyun & Akıllı Sansürleme:** Oyun hikâyelerindeki özel isimler, seri adları ve ipucu kelimeler `SansurServisi` ile otomatik olarak gizlenir ve özel sansür etiketleriyle (`[?]`) sunulur.
- **Esnek Tahmin Motoru:** Levenshtein benzerlik hesaplaması, Türkçe karakter normalizasyonu, `"The "` / alt başlık esnekliği ve Roma–Arap rakamı (`III` ↔ `3`, `V` ↔ `5`) eşleştirmesi.
- **İpucu, Seri & Coin Ekonomisi:**
  - 2 kademeli ipucu sistemi: maskeli oyun adı kalıbı (`W______ 3`) ve bulanıklaştırılmış kapak görseli.
  - Her gün `00:00`'dan sonra alınabilen günlük ücretsiz Coin bonusu (canlı geri sayım sayaçlı) ve Coin ile puan kaybetmeden ipucu açma.
  - Hatasız art arda çözümlerde seri (streak) bonusu.
- **Kimlik Doğrulama & Güvenlik:**
  - Kullanıcı adı/e-posta + şifre ile giriş, **Google ile giriş** ve gerçek **e-posta doğrulamalı kayıt** (Gmail, Hotmail, Outlook vb.).
  - Hatalı giriş denemelerinde otomatik geçici kilitleme (brute-force koruması).
  - Yönetici (admin) yetki kontrolleri ve kalıcı **Hesabı Sil** özelliği.
- **Sosyal & Profil Özellikleri:**
  - **Liderlik Tablosu:** İlk 3 oyuncu için podyum görünümü ve ilk 3 dışındaki oyuncular için altta sabit sıralama çubuğu.
  - **Profil & Aylık Aktiflik Takvimi:** GitHub tarzı ay/yıl seçicili günlük çözüm aktifliği ızgarası ve telefon galerisinden profil fotoğrafı yükleme.
  - **Oyuncu ID (`SH-XXXXXX`) & Arkadaşlık Sistemi:** ID ile arkadaşlık isteği gönderme, kabul/reddetme ve arkadaş profili görüntüleme.
  - **Puanlarım:** Çözülen oyunların üzerine tıklayarak sansürsüz tam hikâyesini okuma.
- **Tasarım & Dil Desteği:** StoryHunt renk paletine uygun **Açık / Karanlık Mod** ve **Türkçe / İngilizce** dil desteği.

### Güvenlik Mimarisi

- **Belge / Satır Düzeyinde Güvenlik ([firestore.rules](firestore.rules)):**
  - Oturumsuz erişim tamamen kapalıdır (`request.auth != null`).
  - E-posta adresleri Firestore kullanıcı belgelerinde tutulmaz; yalnızca Firebase Auth içinde gizli kalır.
  - Normal kullanıcılar yalnızca kendi `users/{uid}` belgelerini oluşturabilir, güncelleyebilir ve silebilir (`admin`, `kullaniciAdi`, `arkadasKodu` kilitlidir).
  - Güncelleme kurallarında `email_verified` kontrolü ile puan/coin/çözülen oyun artış sınırları uygulanır.
  - `oyunlar` koleksiyonu üzerinde yazma yetkisi hem Firestore kurallarında (`esAdmin()`) hem de servis katmanında yalnızca yöneticilere aittir.
- **Release Güvenliği & Bağımlılık Denetimi:**
  - Android release derlemelerinde R8/ProGuard küçültme ve kod gizleme (`isMinifyEnabled = true`, `isShrinkResources = true`, `proguard-rules.pro`) etkindir.
  - Güvenli release komutu:
    ```bash
    flutter build appbundle --release --obfuscate --split-debug-info=build/debug-info
    ```
  - **GitHub Dependabot** (`.github/dependabot.yml`) ile haftalık otomatik paket güvenlik taraması aktiftir.
- **Üretim Yol Haritası:** Proje ücretsiz Firebase Spark planı için geliştirilmiştir. Ticari mağaza yayını aşamasında puan/coin mutasyonlarının Firebase Cloud Functions (Blaze) üzerine taşınması planlanmaktadır.

### Kurulum

Hassas Firebase yapılandırma dosyaları güvenlik nedeniyle `.gitignore` ile hariç tutulmuştur:

1. Bağımlılıkları yükleyin:
   ```bash
   flutter pub get
   ```
2. Kendi Firebase projenizi bağlayın:
   ```bash
   flutterfire configure
   ```
3. Uygulamayı başlatın:
   ```bash
   flutter run
   ```

### Testler & CI

```bash
flutter analyze
flutter test
```

Her `main` push ve pull request'inde GitHub Actions (`.github/workflows/ci.yml`) otomatik olarak `flutter analyze` ve `flutter test` kontrollerini çalıştırır.

### Lisans ve Kaynak Bildirimi

- Bu proje [MIT Lisansı](LICENSE) ile lisanslanmıştır.
- Oyun özetleri **Vikipedi** kaynaklıdır ve **CC BY-SA 4.0** lisansı kapsamında kullanılmaktadır.
