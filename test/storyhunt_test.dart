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

    test('2 harfli özel karakter isimlerini (örn. Yu) sansürler, TV/ve kelimelerini korur', () {
      final oyun = Oyun(
        id: 'p4g',
        ad: 'Persona 4 Golden',
        tur: 'JRPG',
        yil: 2012,
        ozet:
            "11 Nisan 2011'de Yu Narukami, amcası Ryotaro Dojima ile yaşamak için Inaba'ya gelir. Bir TV spikeri kaybolur; Yu ve arkadaşları gizemi çözer.",
      );

      final gizli = oyun.gizliOzet;
      expect(gizli, isNot(contains('Yu')));
      expect(gizli, isNot(contains('Narukami')));
      expect(gizli, contains('TV'));
      expect(gizli, contains('ve'));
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
      final havuz = [
        Oyun(id: 'd1', ad: 'Portal 2', tur: 'Bulmaca', yil: 2011, ozet: 'Özet 1'),
        Oyun(id: 'd2', ad: 'Celeste', tur: 'Platform', yil: 2018, ozet: 'Özet 2'),
        Oyun(id: 'd3', ad: 'BioShock', tur: 'Nişancı', yil: 2007, ozet: 'Özet 3'),
      ];

      final gun1a = GunlukOyunServisi.gununOyunuSec(havuz, DateTime(2026, 12, 27));
      final gun1b = GunlukOyunServisi.gununOyunuSec(havuz, DateTime(2026, 12, 27, 23, 59));
      final gun2 = GunlukOyunServisi.gununOyunuSec(havuz, DateTime(2026, 12, 28));

      expect(gun1a, isNotNull);
      expect(gun1a!.id, equals(gun1b!.id));
      expect(gun1a.id, isNot(equals(gun2!.id)));
    });

    test('GunlukOyunServisi boş veya özetsiz havuzda null döner', () {
      expect(GunlukOyunServisi.gununOyunuSec([], DateTime(2026, 12, 27)), isNull);
      expect(
        GunlukOyunServisi.gununOyunuSec(
          [Oyun(id: 'd1', ad: 'Boş', tur: 'Aksiyon', yil: 2020, ozet: '')],
          DateTime(2026, 12, 27),
        ),
        isNull,
      );
    });
  });
}
