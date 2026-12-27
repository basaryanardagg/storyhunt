import '../models/oyun.dart';

/// Firestore'daki `gunluk_oyunlar` havuzundan tarihe göre (00:00 sıfırlamalı)
/// deterministik olarak Günün Oyunu'nu seçer.
/// Normal `oyunlar` koleksiyonundan tamamen ayrıdır; sıfır Vikipedi beklemesi ile anında açılır.
class GunlukOyunServisi {
  GunlukOyunServisi._();

  static String tarihAnahtari(DateTime tarih) =>
      '${tarih.year.toString().padLeft(4, '0')}-'
      '${tarih.month.toString().padLeft(2, '0')}-'
      '${tarih.day.toString().padLeft(2, '0')}';

  /// Verilen [havuz] içinden [tarih] için o günün oyununu deterministik seçer.
  /// Özeti olmayan oyunları atlar; havuz boşsa `null` döner.
  static Oyun? gununOyunuSec(List<Oyun> havuz, DateTime tarih) {
    final gecerli = havuz.where((o) => o.ozet.trim().isNotEmpty).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    if (gecerli.isEmpty) return null;

    final gunSayisi = DateTime.utc(tarih.year, tarih.month, tarih.day)
        .difference(DateTime.utc(2025, 1, 1))
        .inDays;
    final indeks =
        ((gunSayisi % gecerli.length) + gecerli.length) % gecerli.length;
    return gecerli[indeks];
  }
}
