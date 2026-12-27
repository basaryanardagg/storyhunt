import 'package:flutter_test/flutter_test.dart';
import 'package:oyun_sahnesi/models/kullanici.dart';
import 'package:oyun_sahnesi/models/oyun.dart';
import 'package:oyun_sahnesi/services/gunluk_oyun_servisi.dart';
import 'package:oyun_sahnesi/services/sansur_servisi.dart';
import 'package:oyun_sahnesi/services/skor_paylasim.dart';

void main() {
  group('SansurServisi', () {
    test('oyun adı varyantlarını ve alt başlıkları otomatik yakalar', () {
      final kelimeler = SansurServisi.otomatikKelimeler(
        ad: 'The Witcher 3: Wild Hunt',
        metin:
            'Geralt of Rivia, kayıp kızı Ciri karakterini aramak için kıtayı dolaşır.',
      );

      expect(kelimeler, contains('The Witcher 3: Wild Hunt'));
      expect(kelimeler, contains('The Witcher 3'));
      expect(kelimeler, contains('Witcher 3'));
      expect(kelimeler, contains('Wild Hunt'));
      expect(kelimeler, contains('Ciri'));
    });

    test('CamelCase özel oyun terimlerini sansür listesine ekler', () {
      final kelimeler = SansurServisi.otomatikKelimeler(
        ad: 'Portal',
        metin: 'Oyuncu, yapay zeka GLaDOS tarafından test odalarına alınır.',
      );

      expect(kelimeler, contains('GLaDOS'));
    });

    test('yaygın bağlaç ve durak kelimelerini gereksiz yere gizlemez', () {
      final kelimeler = SansurServisi.otomatikKelimeler(
        ad: 'Hades',
        metin: 'Bu oyun sırasında karakter yeraltından kaçmaya çalışır.',
      );

      expect(kelimeler, isNot(contains('Bu')));
      expect(kelimeler, isNot(contains('oyun')));
      expect(kelimeler, isNot(contains('karakter')));
    });
  });

  group('Oyun sansürleme (gizliMetin)', () {
    test('tam kelime sınırlarına uyar, başka kelimeleri bozmaz', () {
      final oyun = Oyun(
        id: 'test_1',
        ad: 'Kane',
        tur: 'Aksiyon',
        yil: 2020,
        ozet: 'Karakter Kane karanlık bir şehirde hayatta kalmaya çalışır.',
      );

      final gizli = oyun.gizliOzet;
      expect(gizli, contains('Karakter'));
      expect(gizli, contains('[?]'));
      expect(gizli, isNot(contains('Kane')));
    });

    test('manuel gizlenecek kelimeleri de uygular', () {
      final oyun = Oyun(
        id: 'test_2',
        ad: 'Hollow Knight',
        tur: 'Metroidvania',
        yil: 2017,
        ozet: 'Sessiz şövalye eski bir krallığın derinliklerine iner.',
        gizle: const ['şövalye', 'krallığın'],
      );

      final gizli = oyun.gizliOzet;
      expect(gizli, isNot(contains('şövalye')));
      expect(gizli, isNot(contains('krallığın')));
    });
  });

  group('Kullanici modeli ve güvenlik', () {
    test('deterministik ve geçerli formatta SH-XXXXXX arkadaş kodu üretir', () {
      final kod1 = Kullanici.varsayilanKod('uid_abc_123');
      final kod2 = Kullanici.varsayilanKod('uid_abc_123');

      expect(kod1, equals(kod2));
      expect(RegExp(r'^SH-[A-Z0-9]{6}$').hasMatch(kod1), isTrue);
    });

    test('toMap hassas eposta alanını içermez ve varsayılan coin 50 olur', () {
      const k = Kullanici(uid: 'u1', kullaniciAdi: 'oyuncu1');
      final map = k.toMap();

      expect(map.containsKey('eposta'), isFalse);
      expect(map['coin'], equals(50));
      expect(map['puan'], equals(0));
      expect(map['admin'], isFalse);
    });

    test('fromMap ve copyWith alanları tutarlı taşır', () {
      final k = Kullanici.fromMap('u2', {
        'kullaniciAdi': 'baris',
        'puan': 40,
        'coin': 80,
        'cozulenOyunlar': ['g1', 'g2'],
        'gunlukAktiflik': {'2026-12-26': 2},
      });

      expect(k.puan, equals(40));
      expect(k.coin, equals(80));
      expect(k.cozulenOyunlar.length, equals(2));
      expect(k.gunlukAktiflik['2026-12-26'], equals(2));

      final guncel = k.copyWith(puan: 52, coin: 60);
      expect(guncel.puan, equals(52));
      expect(guncel.coin, equals(60));
      expect(guncel.kullaniciAdi, equals('baris'));
    });
  });

  group('SkorPaylasim ve GunlukOyunServisi', () {
    test('SkorPaylasim spoiler olmadan Wordle tarzı metin üretir', () {
      final metin = SkorPaylasim.metinOlustur(
        yanlisSayisi: 2,
        ipucuSayisi: 1,
        seri: 3,
        ingilizce: false,
        asamaNo: 5,
      );

      expect(metin, contains('StoryHunt 🔎 #5'));
      expect(metin, contains('❌❌🟩 3. denemede bildim!'));
      expect(metin, contains('İpucu: 1'));
      expect(metin, contains('Seri: 3'));
    });

    test('GunlukOyunServisi aynı gün aynı oyunu, farklı gün farklı oyunu seçer', () {
      final gun1a = GunlukOyunServisi.gununAdayi(DateTime(2026, 12, 27));
      final gun1b = GunlukOyunServisi.gununAdayi(DateTime(2026, 12, 27, 23, 59));
      final gun2 = GunlukOyunServisi.gununAdayi(DateTime(2026, 12, 28));

      expect(gun1a.ad, equals(gun1b.ad));
      expect(gun1a.ad, isNot(equals(gun2.ad)));
    });

    test('GunlukOyunServisi haricAdlar içindeki mevcut oyunları atlar', () {
      final tarih = DateTime(2026, 12, 27);
      final normal = GunlukOyunServisi.gununAdayi(tarih);
      final haricli = GunlukOyunServisi.gununAdayi(
        tarih,
        haricAdlar: {normal.ad},
      );

      expect(haricli.ad.toLowerCase(), isNot(equals(normal.ad.toLowerCase())));
    });
  });
}
