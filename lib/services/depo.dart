import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import '../models/kullanici.dart';
import '../models/oyun.dart';

class DepoHatasi implements Exception {
  final String mesaj;
  DepoHatasi(this.mesaj);
  @override
  String toString() => mesaj;
}

class EpostaDogrulanmadiHatasi implements Exception {
  const EpostaDogrulanmadiHatasi();
}

class Depo {
  Depo({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  static const _alanAdi = 'oyunsahnesi.app';
  static final _kullaniciAdiDeseni = RegExp(r'^[a-z0-9_]{3,20}$');
  static final _epostaDeseni = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static bool _googleHazir = false;

  CollectionReference<Map<String, dynamic>> get _kullaniciKoleksiyonu =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _oyunKoleksiyonu =>
      _db.collection('oyunlar');
  CollectionReference<Map<String, dynamic>> get _gunlukOyunKoleksiyonu =>
      _db.collection('gunluk_oyunlar');

  static String _eposta(String kullaniciAdi) =>
      '${kullaniciAdi.toLowerCase()}@$_alanAdi';

  String? get mevcutFotoUrl => _auth.currentUser?.photoURL;

  // ---------- Oturum ----------

  Future<Kullanici> kayitOl(
    String kullaniciAdi,
    String sifre, {
    String? eposta,
  }) async {
    final ad = kullaniciAdi.trim().toLowerCase();
    if (!_kullaniciAdiDeseni.hasMatch(ad)) {
      throw DepoHatasi(
        'Kullanıcı adı 3-20 karakter olmalı; yalnızca küçük harf, rakam ve _ kullanın',
      );
    }
    final temizEposta = (eposta ?? '').trim().toLowerCase();
    final gercekEposta = temizEposta.isNotEmpty;
    if (gercekEposta && !_epostaDeseni.hasMatch(temizEposta)) {
      throw DepoHatasi('Geçerli bir e-posta adresi girin');
    }
    if (sifre.length < 6) {
      throw DepoHatasi('Şifre en az 6 karakter olmalı');
    }

    try {
      final kayitEposta = gercekEposta ? temizEposta : _eposta(ad);
      final cred = await _auth.createUserWithEmailAndPassword(
        email: kayitEposta,
        password: sifre,
      );

      // Kullanıcı artık oturum açtığı için Firestore'da benzersiz nick kontrolü yapılabilir
      try {
        final ayniAd = await _kullaniciKoleksiyonu
            .where('kullaniciAdi', isEqualTo: ad)
            .limit(1)
            .get();
        if (ayniAd.docs.isNotEmpty) {
          await cred.user!.delete();
          throw DepoHatasi('Bu kullanıcı adı zaten alınmış');
        }
      } on DepoHatasi {
        rethrow;
      } catch (_) {
        // Sorgu kısıtlıysa kaydı engelleme
      }

      final k = Kullanici(
        uid: cred.user!.uid,
        kullaniciAdi: ad,
      );
      await _kullaniciKoleksiyonu.doc(k.uid).set(k.toMap());
      if (gercekEposta) {
        await cred.user!.sendEmailVerification();
      }
      return k;
    } on DepoHatasi {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw DepoHatasi(_hataMesaji(e));
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> dogrulamaEpostasiGonder() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw DepoHatasi('Aktif oturum bulunamadı');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw DepoHatasi(_hataMesaji(e));
    }
  }

  Future<void> sifreSifirlamaGonder(String eposta) async {
    final temiz = eposta.trim().toLowerCase();
    if (!_epostaDeseni.hasMatch(temiz)) {
      throw DepoHatasi('Geçerli bir e-posta adresi girin');
    }
    try {
      await _auth.sendPasswordResetEmail(email: temiz);
    } on FirebaseAuthException catch (e) {
      throw DepoHatasi(_hataMesaji(e));
    }
  }

  Future<bool> epostaDogrulandiMi() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  bool _dogrulamaGerekliMi(User user) {
    final email = (user.email ?? '').toLowerCase();
    if (email.isEmpty || email.endsWith('@$_alanAdi')) return false;
    final sifreSaglayici = user.providerData.any(
      (p) => p.providerId == 'password',
    );
    return sifreSaglayici && !user.emailVerified;
  }

  Future<Kullanici> girisYap(String girisBilgisi, String sifre) async {
    final girdi = girisBilgisi.trim().toLowerCase();
    if (girdi.isEmpty) {
      throw DepoHatasi('Kullanıcı adı veya e-posta gerekli');
    }
    try {
      final email = girdi.contains('@') ? girdi : _eposta(girdi);

      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: sifre,
      );
      final user = cred.user!;
      if (_dogrulamaGerekliMi(user)) {
        throw const EpostaDogrulanmadiHatasi();
      }
      final k = await kullaniciGetir(user.uid);
      if (k == null) {
        throw DepoHatasi('Kullanıcı bilgisi bulunamadı');
      }
      return k;
    } on EpostaDogrulanmadiHatasi {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw DepoHatasi(_hataMesaji(e));
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<Kullanici> googleIleGiris() async {
    try {
      final UserCredential cred;
      if (kIsWeb) {
        cred = await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        if (!_googleHazir) {
          await GoogleSignIn.instance.initialize();
          _googleHazir = true;
        }
        final hesap = await GoogleSignIn.instance.authenticate();
        final idToken = hesap.authentication.idToken;
        final credential = GoogleAuthProvider.credential(idToken: idToken);
        cred = await _auth.signInWithCredential(credential);
      }

      final user = cred.user!;
      final mevcut = await kullaniciGetir(user.uid);
      if (mevcut != null) return mevcut;

      final k = Kullanici(
        uid: user.uid,
        kullaniciAdi: _googleKullaniciAdi(user),
      );
      await _kullaniciKoleksiyonu.doc(user.uid).set(k.toMap());
      return k;
    } on FirebaseAuthException catch (e) {
      throw DepoHatasi(_hataMesaji(e));
    } on GoogleSignInException {
      throw DepoHatasi('Google girişi iptal edildi veya başarısız oldu');
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  String _googleKullaniciAdi(User user) {
    final kaynak = (user.email ?? user.displayName ?? 'oyuncu')
        .split('@')
        .first;
    var temiz = kaynak.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
    if (temiz.length < 3) temiz = 'oyuncu_${user.uid.substring(0, 4)}';
    return temiz.length > 20 ? temiz.substring(0, 20) : temiz;
  }

  Future<Kullanici?> oturumuGetir() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
    } catch (_) {}
    final guncelUser = _auth.currentUser;
    if (guncelUser == null || _dogrulamaGerekliMi(guncelUser)) {
      return null;
    }
    return kullaniciGetir(guncelUser.uid);
  }

  Future<void> cikisYap() async {
    await _auth.signOut();
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Google oturumu yoksa ya da başlatılmamışsa hata yutulur.
      }
    }
  }

  Future<void> hesabiSil() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw DepoHatasi('Aktif oturum bulunamadı');
    }
    final uid = user.uid;
    final ref = _kullaniciKoleksiyonu.doc(uid);
    Map<String, dynamic>? yedek;
    try {
      final snap = await ref.get();
      yedek = snap.data();
      if (snap.exists) {
        await ref.delete();
      }
      await user.delete();
      if (!kIsWeb) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }
    } on FirebaseAuthException catch (e) {
      if (yedek != null) {
        try {
          await ref.set(yedek);
        } catch (_) {}
      }
      if (e.code == 'requires-recent-login') {
        throw DepoHatasi(
          'Güvenlik nedeniyle hesabı silmek için çıkış yapıp yeniden giriş yapmalısınız',
        );
      }
      throw DepoHatasi(_hataMesaji(e));
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  String _hataMesaji(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Kullanıcı adı veya şifre hatalı (kod: ${e.code})';
      case 'email-already-in-use':
        return 'Bu e-posta adresi zaten kullanımda';
      case 'invalid-email':
        return 'Geçersiz e-posta adresi';
      case 'weak-password':
        return 'Şifre en az 6 karakter olmalı';
      case 'network-request-failed':
        return 'İnternet bağlantısı yok';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı, biraz sonra tekrar deneyin';
      case 'operation-not-allowed':
        return 'Bu giriş yöntemi Firebase\'de açık değil (kod: ${e.code})';
      default:
        return 'Giriş hatası: ${e.code}';
    }
  }

  // ---------- Kullanıcılar ----------

  Future<Kullanici?> kullaniciGetir(String uid) async {
    try {
      final ref = _kullaniciKoleksiyonu.doc(uid);
      final doc = await ref.get();
      if (!doc.exists) return null;
      final veri = doc.data()!;
      final k = Kullanici.fromMap(uid, veri);

      // Yalnızca oturum açan kullanıcının KENDİ belgesindeki eksik alanları güncelle
      final aktifUser = _auth.currentUser;
      if (aktifUser != null && aktifUser.uid == uid) {
        final guncelleme = <String, dynamic>{};
        final mevcutKod = (veri['arkadasKodu'] as String? ?? '').trim();
        if (mevcutKod.isEmpty) {
          guncelleme['arkadasKodu'] = k.arkadasKodu;
        }
        final authFoto = (aktifUser.photoURL ?? '').trim();
        final mevcutFoto = (veri['fotoUrl'] as String? ?? '').trim();
        if (authFoto.isNotEmpty && mevcutFoto.isEmpty) {
          guncelleme['fotoUrl'] = authFoto;
        }
        if (guncelleme.isNotEmpty) {
          try {
            await ref.update(guncelleme);
          } catch (_) {}
        }
      }
      return k;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> profilFotoGuncelle(String uid, String fotoVerisi) async {
    try {
      await _kullaniciKoleksiyonu.doc(uid).update({'fotoUrl': fotoVerisi});
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  /// Karşılıklı gidenIstekler eşleşmesine göre arkadaşları ve gelen istekleri getirir.
  /// Her kullanıcı yalnızca KENDİ belgesine yazdığı için Firestore permission-denied oluşmaz.
  Future<({List<Kullanici> arkadaslar, List<Kullanici> gelenIstekler})>
  arkadasDurumuGetir(String benimUid) async {
    try {
      final tum = await kullanicilar();
      final benim = tum.where((k) => k.uid == benimUid).firstOrNull;
      if (benim == null) {
        return (arkadaslar: <Kullanici>[], gelenIstekler: <Kullanici>[]);
      }

      final arkadaslar = <Kullanici>[];
      final gelenIstekler = <Kullanici>[];

      for (final diger in tum) {
        if (diger.uid == benimUid) continue;
        final benGonderdim =
            benim.gidenIstekler.contains(diger.uid) ||
            benim.arkadaslar.contains(diger.uid);
        final oGonderdi =
            diger.gidenIstekler.contains(benimUid) ||
            diger.arkadaslar.contains(benimUid);

        if (benGonderdim && oGonderdi) {
          arkadaslar.add(diger);
        } else if (oGonderdi &&
            !benGonderdim &&
            !benim.reddedilenIstekler.contains(diger.uid)) {
          gelenIstekler.add(diger);
        }
      }

      arkadaslar.sort((a, b) => b.puan.compareTo(a.puan));
      return (arkadaslar: arkadaslar, gelenIstekler: gelenIstekler);
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  String _arkadasKoduTemizle(String ham) {
    final temiz = ham.trim().toUpperCase().replaceAll(' ', '');
    if (temiz.isEmpty) return '';
    return temiz.startsWith('SH-') ? temiz : 'SH-$temiz';
  }

  Future<String> arkadaslikIstegiGonder(
    String benimUid,
    String hedefKodHam,
  ) async {
    final kod = _arkadasKoduTemizle(hedefKodHam);
    if (kod.length < 9) {
      throw DepoHatasi('Geçerli bir oyuncu ID girin (ör. SH-ABC123)');
    }
    try {
      final tum = await kullanicilar();
      final hedef = tum
          .where((k) => k.arkadasKodu.toUpperCase() == kod)
          .firstOrNull;
      final benim = tum.where((k) => k.uid == benimUid).firstOrNull;

      if (hedef == null) {
        throw DepoHatasi('Bu ID ile kayıtlı oyuncu bulunamadı');
      }
      if (hedef.uid == benimUid) {
        throw DepoHatasi('Kendine arkadaşlık isteği gönderemezsin');
      }

      final benGonderdim =
          benim != null &&
          (benim.gidenIstekler.contains(hedef.uid) ||
              benim.arkadaslar.contains(hedef.uid));
      final oGonderdi =
          hedef.gidenIstekler.contains(benimUid) ||
          hedef.arkadaslar.contains(benimUid);

      if (benGonderdim && oGonderdi) {
        throw DepoHatasi('Bu oyuncu zaten arkadaşın');
      }
      if (benGonderdim) {
        throw DepoHatasi('Bu oyuncuya zaten istek gönderdin');
      }

      // Yalnızca KENDİ belgemizi güncelliyoruz (permission-denied olmaz)
      await _kullaniciKoleksiyonu.doc(benimUid).update({
        'gidenIstekler': FieldValue.arrayUnion([hedef.uid]),
        'reddedilenIstekler': FieldValue.arrayRemove([hedef.uid]),
      });

      return oGonderdi
          ? '${hedef.kullaniciAdi} ile arkadaş oldunuz!'
          : '${hedef.kullaniciAdi} adlı oyuncuya arkadaşlık isteği gönderildi';
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> arkadaslikKabulEt(
    String benimUid,
    String istekGonderenUid,
  ) async {
    try {
      await _kullaniciKoleksiyonu.doc(benimUid).update({
        'gidenIstekler': FieldValue.arrayUnion([istekGonderenUid]),
        'reddedilenIstekler': FieldValue.arrayRemove([istekGonderenUid]),
      });
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> arkadaslikReddet(
    String benimUid,
    String istekGonderenUid,
  ) async {
    try {
      await _kullaniciKoleksiyonu.doc(benimUid).update({
        'gidenIstekler': FieldValue.arrayRemove([istekGonderenUid]),
        'reddedilenIstekler': FieldValue.arrayUnion([istekGonderenUid]),
      });
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> arkadasSil(String benimUid, String arkadasUid) async {
    try {
      await _kullaniciKoleksiyonu.doc(benimUid).update({
        'gidenIstekler': FieldValue.arrayRemove([arkadasUid]),
        'arkadaslar': FieldValue.arrayRemove([arkadasUid]),
        'reddedilenIstekler': FieldValue.arrayUnion([arkadasUid]),
      });
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<List<Kullanici>> kullanicilar() async {
    try {
      final snap = await _kullaniciKoleksiyonu.get();
      return snap.docs.map((d) => Kullanici.fromMap(d.id, d.data())).toList();
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  /// Oyunu çözer, puanı ekler. Aynı oyun ikinci kez puanlanmaz.
  Future<void> oyunuCoz(String uid, String oyunId, int puan) async {
    final ref = _kullaniciKoleksiyonu.doc(uid);
    final simdi = DateTime.now();
    final bugunKey =
        '${simdi.year.toString().padLeft(4, '0')}-'
        '${simdi.month.toString().padLeft(2, '0')}-'
        '${simdi.day.toString().padLeft(2, '0')}';
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final veri = snap.data() ?? {};
        final cozulen = List<String>.from(veri['cozulenOyunlar'] ?? const []);
        if (cozulen.contains(oyunId)) return;
        final aktiflik = <String, int>{};
        final ham = veri['gunlukAktiflik'];
        if (ham is Map) {
          ham.forEach((k, v) {
            if (k is String && v is num) aktiflik[k] = v.toInt();
          });
        }
        aktiflik[bugunKey] = (aktiflik[bugunKey] ?? 0) + 1;
        tx.update(ref, {
          'cozulenOyunlar': [...cozulen, oyunId],
          'puan': ((veri['puan'] as num?)?.toInt() ?? 0) + puan,
          'gunlukAktiflik': aktiflik,
        });
      });
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  /// Coin bakiyesini artırır veya azaltır (harcama için yetersiz bakiye kontrolü yapar).
  /// İleride reklam ödülü veya uygulama içi satın alma (IAP) buraya doğrudan bağlanabilir.
  Future<int> coinDegistir(String uid, int fark) async {
    final ref = _kullaniciKoleksiyonu.doc(uid);
    try {
      var yeniBakiye = 0;
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final mevcut = (snap.data()?['coin'] as num?)?.toInt() ?? 50;
        if (fark < 0 && mevcut + fark < 0) {
          throw DepoHatasi('Yetersiz coin bakiyesi');
        }
        yeniBakiye = (mevcut + fark).clamp(0, 1 << 30);
        tx.update(ref, {'coin': yeniBakiye});
      });
      return yeniBakiye;
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  /// Günlük ücretsiz coin bonusu (günde 1 kez).
  Future<int> gunlukCoinAl(String uid, {int miktar = 30}) async {
    final ref = _kullaniciKoleksiyonu.doc(uid);
    final simdi = DateTime.now();
    final bugunKey =
        '${simdi.year.toString().padLeft(4, '0')}-'
        '${simdi.month.toString().padLeft(2, '0')}-'
        '${simdi.day.toString().padLeft(2, '0')}';
    try {
      var yeniBakiye = 0;
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final veri = snap.data() ?? {};
        final sonTarih = (veri['sonCoinTarihi'] as String? ?? '').trim();
        if (sonTarih == bugunKey) {
          throw DepoHatasi('Bugünkü günlük coin bonusunu zaten aldın');
        }
        final mevcut = (veri['coin'] as num?)?.toInt() ?? 50;
        yeniBakiye = mevcut + miktar;
        tx.update(ref, {
          'coin': yeniBakiye,
          'sonCoinTarihi': bugunKey,
        });
      });
      return yeniBakiye;
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  /// Günün özel oyununu tamamlar (+12 puan ve günlük seri güncellenir).
  Future<({int yeniPuan, int gunlukSeri, bool zatenTamamlandi})>
  gunlukOyunuTamamla(String uid, {int puan = 12}) async {
    final ref = _kullaniciKoleksiyonu.doc(uid);
    final simdi = DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    final dun = bugun.subtract(const Duration(days: 1));
    String key(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    final bugunKey = key(bugun);
    final dunKey = key(dun);

    try {
      var yeniPuan = 0;
      var yeniSeri = 1;
      var zatenTamamlandi = false;

      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final veri = snap.data() ?? {};
        final mevcutPuan = (veri['puan'] as num?)?.toInt() ?? 0;
        final eskiTarih = (veri['sonGunlukTarihi'] as String? ?? '').trim();
        final eskiSeri = (veri['gunlukSeri'] as num?)?.toInt() ?? 0;

        if (eskiTarih == bugunKey) {
          zatenTamamlandi = true;
          yeniPuan = mevcutPuan;
          yeniSeri = eskiSeri;
          return;
        }

        yeniSeri = eskiTarih == dunKey ? eskiSeri + 1 : 1;
        yeniPuan = mevcutPuan + puan;

        final aktiflik = <String, int>{};
        final ham = veri['gunlukAktiflik'];
        if (ham is Map) {
          ham.forEach((k, v) {
            if (k is String && v is num) aktiflik[k] = v.toInt();
          });
        }
        aktiflik[bugunKey] = (aktiflik[bugunKey] ?? 0) + 1;

        tx.update(ref, {
          'puan': yeniPuan,
          'sonGunlukTarihi': bugunKey,
          'gunlukSeri': yeniSeri,
          'gunlukAktiflik': aktiflik,
        });
      });

      return (
        yeniPuan: yeniPuan,
        gunlukSeri: yeniSeri,
        zatenTamamlandi: zatenTamamlandi,
      );
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  /// Yanlış tahminde puanı düşürür, en az 0 olacak şekilde.
  Future<void> puanDus(String uid, int miktar) async {
    final ref = _kullaniciKoleksiyonu.doc(uid);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final mevcut = (snap.data()?['puan'] as num?)?.toInt() ?? 0;
        final yeni = (mevcut - miktar).clamp(0, 1 << 30);
        tx.update(ref, {'puan': yeni});
      });
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  // ---------- Oyunlar ----------

  Future<void> _adminYetkisiDogrula() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw DepoHatasi('Bu işlem için oturum açmanız gerekiyor');
    }
    final doc = await _kullaniciKoleksiyonu.doc(user.uid).get();
    final isAdmin = doc.data()?['admin'] as bool? ?? false;
    if (!isAdmin) {
      throw DepoHatasi('Bu işlem için yönetici yetkisi gerekli');
    }
  }

  Future<List<Oyun>> oyunlar() async {
    try {
      final snap = await _oyunKoleksiyonu.get();
      return snap.docs
          .map((d) => Oyun.fromJson({...d.data(), 'id': d.id}))
          .toList();
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> oyunKaydet(Oyun o) async {
    try {
      await _adminYetkisiDogrula();
      await _oyunKoleksiyonu.doc(o.id).set(o.toJson());
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> oyunGuncelle(Oyun o) async {
    try {
      await _adminYetkisiDogrula();
      await _oyunKoleksiyonu.doc(o.id).set(o.toJson());
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  /// Oyunu siler ve tüm kullanıcılardan çözülmüş kaydını temizler.
  Future<void> oyunSil(String id) async {
    try {
      await _adminYetkisiDogrula();
      final batch = _db.batch();
      batch.delete(_oyunKoleksiyonu.doc(id));
      final etkilenen = await _kullaniciKoleksiyonu
          .where('cozulenOyunlar', arrayContains: id)
          .get();
      for (final doc in etkilenen.docs) {
        batch.update(doc.reference, {
          'cozulenOyunlar': FieldValue.arrayRemove([id]),
        });
      }
      await batch.commit();
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  // ---------- Günlük Oyunlar ----------

  Future<List<Oyun>> gunlukOyunlar() async {
    try {
      final snap = await _gunlukOyunKoleksiyonu.get();
      return snap.docs
          .map((d) => Oyun.fromJson({...d.data(), 'id': d.id}))
          .toList();
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> gunlukOyunKaydet(Oyun o) async {
    try {
      await _adminYetkisiDogrula();
      await _gunlukOyunKoleksiyonu.doc(o.id).set(o.toJson());
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> gunlukOyunGuncelle(Oyun o) async {
    try {
      await _adminYetkisiDogrula();
      await _gunlukOyunKoleksiyonu.doc(o.id).set(o.toJson());
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }

  Future<void> gunlukOyunSil(String id) async {
    try {
      await _adminYetkisiDogrula();
      await _gunlukOyunKoleksiyonu.doc(id).delete();
    } on DepoHatasi {
      rethrow;
    } on FirebaseException catch (e) {
      throw DepoHatasi('Veritabanı hatası: ${e.code}');
    }
  }
}
