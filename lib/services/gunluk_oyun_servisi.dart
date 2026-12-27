import '../models/oyun.dart';
import 'wiki_servisi.dart';

class GunlukOyunAdayi {
  final String ad;
  final int yil;
  final String tur;

  const GunlukOyunAdayi({
    required this.ad,
    required this.yil,
    required this.tur,
  });
}

/// Normal aşamalardan bağımsız, otonom çalışan Günün Oyunu servisi.
/// Her gün 00:00'da tarihe göre tüm oyuncular için aynı oyunu deterministik seçer.
class GunlukOyunServisi {
  GunlukOyunServisi._();

  static String? _cacheTarih;
  static Oyun? _cacheOyun;

  static const List<GunlukOyunAdayi> katalog = [
    GunlukOyunAdayi(ad: 'Portal 2', yil: 2011, tur: 'Bulmaca platform'),
    GunlukOyunAdayi(ad: 'Hades', yil: 2020, tur: 'Roguelike'),
    GunlukOyunAdayi(ad: 'Celeste', yil: 2018, tur: 'Platform'),
    GunlukOyunAdayi(ad: 'BioShock', yil: 2007, tur: 'Nişancı'),
    GunlukOyunAdayi(ad: 'Dishonored', yil: 2012, tur: 'Gizlilik aksiyon'),
    GunlukOyunAdayi(ad: 'Control', yil: 2019, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Outer Wilds', yil: 2019, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Undertale', yil: 2015, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Cuphead', yil: 2017, tur: 'Aksiyon platform'),
    GunlukOyunAdayi(ad: 'Hollow Knight', yil: 2017, tur: 'Metroidvania'),
    GunlukOyunAdayi(ad: 'Subnautica', yil: 2018, tur: 'Simülasyon'),
    GunlukOyunAdayi(ad: 'Stardew Valley', yil: 2016, tur: 'Simülasyon'),
    GunlukOyunAdayi(ad: 'Sekiro: Shadows Die Twice', yil: 2019, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Bloodborne', yil: 2015, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Ghost of Tsushima', yil: 2020, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Horizon Zero Dawn', yil: 2017, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Detroit: Become Human', yil: 2018, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Heavy Rain', yil: 2010, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Life Is Strange', yil: 2015, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Alan Wake', yil: 2010, tur: 'Korku'),
    GunlukOyunAdayi(ad: 'Max Payne', yil: 2001, tur: 'Nişancı'),
    GunlukOyunAdayi(ad: 'Mafia', yil: 2002, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'L.A. Noire', yil: 2011, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Sleeping Dogs', yil: 2012, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'Limbo', yil: 2010, tur: 'Bulmaca platform'),
    GunlukOyunAdayi(ad: 'Inside', yil: 2016, tur: 'Bulmaca platform'),
    GunlukOyunAdayi(ad: 'Little Nightmares', yil: 2017, tur: 'Korku'),
    GunlukOyunAdayi(ad: 'Firewatch', yil: 2016, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'It Takes Two', yil: 2021, tur: 'Platform macera'),
    GunlukOyunAdayi(ad: 'Disco Elysium', yil: 2019, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Persona 5', yil: 2016, tur: 'JRPG'),
    GunlukOyunAdayi(ad: 'Nier: Automata', yil: 2017, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Death Stranding', yil: 2019, tur: 'Aksiyon'),
    GunlukOyunAdayi(ad: 'Metal Gear Solid', yil: 1998, tur: 'Gizlilik aksiyon'),
    GunlukOyunAdayi(ad: 'Silent Hill 2', yil: 2001, tur: 'Korku'),
    GunlukOyunAdayi(ad: 'Resident Evil 4', yil: 2005, tur: 'Korku'),
    GunlukOyunAdayi(ad: 'Dead Space', yil: 2008, tur: 'Korku'),
    GunlukOyunAdayi(ad: 'Mass Effect 2', yil: 2010, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Fallout: New Vegas', yil: 2010, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'The Elder Scrolls V: Skyrim', yil: 2011, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Dark Souls', yil: 2011, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Elden Ring', yil: 2022, tur: 'Aksiyon RPG'),
    GunlukOyunAdayi(ad: 'Baldur\'s Gate 3', yil: 2023, tur: 'Sıra tabanlı RPG'),
    GunlukOyunAdayi(ad: 'Red Dead Redemption 2', yil: 2018, tur: 'Aksiyon macera'),
    GunlukOyunAdayi(ad: 'God of War', yil: 2018, tur: 'Aksiyon macera'),
  ];

  static String tarihAnahtari(DateTime tarih) =>
      '${tarih.year.toString().padLeft(4, '0')}-'
      '${tarih.month.toString().padLeft(2, '0')}-'
      '${tarih.day.toString().padLeft(2, '0')}';

  static String _normAd(String s) => s.trim().toLowerCase();

  /// Verilen tarih için deterministik olarak günün oyun adayını döner.
  /// [haricAdlar] içindeki (Firestore'da zaten bulunan) oyunları atlar.
  static GunlukOyunAdayi gununAdayi(
    DateTime tarih, {
    int kaydirma = 0,
    Set<String> haricAdlar = const {},
  }) {
    final temizHaric = haricAdlar.map(_normAd).toSet();
    final uygun = katalog
        .where((a) => !temizHaric.contains(_normAd(a.ad)))
        .toList();
    final havuz = uygun.isNotEmpty ? uygun : katalog;

    final gunSayisi = DateTime.utc(tarih.year, tarih.month, tarih.day)
        .difference(DateTime.utc(2025, 1, 1))
        .inDays;
    final indeks = ((gunSayisi + kaydirma) % havuz.length + havuz.length) %
        havuz.length;
    return havuz[indeks];
  }

  /// Vikipedi'den günün oyununun TR/EN özetini ve kapağını çeker (aynı gün için önbellekli).
  static Future<Oyun?> gununOyununuYukle(
    DateTime tarih, {
    Set<String> haricAdlar = const {},
  }) async {
    final key = tarihAnahtari(tarih);
    if (_cacheTarih == key && _cacheOyun != null) {
      return _cacheOyun;
    }

    // İlk adayda Vikipedi yanıt vermezse sonraki 2 adayı yedek olarak dene
    for (var deneme = 0; deneme < 3; deneme++) {
      final aday = gununAdayi(
        tarih,
        kaydirma: deneme,
        haricAdlar: haricAdlar,
      );
      final sonuclar = await Future.wait([
        WikiServisi.bilgiGetir(aday.ad, yil: aday.yil, dil: 'tr'),
        WikiServisi.bilgiGetir(aday.ad, yil: aday.yil, dil: 'en'),
      ]);
      final tr = sonuclar[0];
      final en = sonuclar[1];
      final ozetTr = (tr?.ozet ?? '').trim();
      final ozetEn = (en?.ozet ?? '').trim();

      if (ozetTr.isNotEmpty || ozetEn.isNotEmpty) {
        final oyun = Oyun(
          id: 'daily_$key',
          ad: aday.ad,
          tur: aday.tur,
          yil: aday.yil,
          ozet: ozetTr.isNotEmpty ? ozetTr : ozetEn,
          ozetEn: ozetEn.isNotEmpty ? ozetEn : ozetTr,
          kapakUrl: tr?.kapakUrl ?? en?.kapakUrl ?? '',
        );
        _cacheTarih = key;
        _cacheOyun = oyun;
        return oyun;
      }
    }
    return null;
  }
}
