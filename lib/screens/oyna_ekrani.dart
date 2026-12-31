import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/kullanici.dart';
import '../models/oyun.dart';
import '../services/depo.dart';
import '../services/gunluk_oyun_servisi.dart';
import '../services/ses_servisi.dart';
import '../services/skor_paylasim.dart';
import '../services/wiki_servisi.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_cuzdan_sheet.dart';
import '../widgets/ui_parts.dart';

const _turCevirileri = <String, String>{
  'Aksiyon RPG': 'Action RPG',
  'Aksiyon': 'Action',
  'Aksiyon macera': 'Action adventure',
  'Aksiyon platform': 'Action platformer',
  'Kart oyunu': 'Card game',
  'Kart roguelike': 'Card roguelike',
  'Gizlilik aksiyon': 'Stealth action',
  'Platform': 'Platform',
  'Platform macera': 'Platform adventure',
  'Bulmaca platform': 'Puzzle platformer',
  'Nişancı': 'Shooter',
  'JRPG': 'JRPG',
  'Battle royale': 'Battle royale',
  'Korku': 'Horror',
  'Dövüş': 'Fighting',
  'Simülasyon': 'Simulation',
  'Roguelike': 'Roguelike',
  'Sıra tabanlı RPG': 'Turn-based RPG',
  'Metroidvania': 'Metroidvania',
};

const _romaSayilari = <String, String>{
  'i': '1',
  'ii': '2',
  'iii': '3',
  'iv': '4',
  'v': '5',
  'vi': '6',
  'vii': '7',
  'viii': '8',
  'ix': '9',
  'x': '10',
};

String _turIngilizce(String tur) => _turCevirileri[tur] ?? tur;

class OynaEkrani extends StatefulWidget {
  final Depo depo;
  final Kullanici kullanici;
  final Oyun? baslangicOyunu;
  final List<Oyun>? oncedenYuklenenOyunlar;
  final bool gunlukMod;

  const OynaEkrani({
    super.key,
    required this.depo,
    required this.kullanici,
    this.baslangicOyunu,
    this.oncedenYuklenenOyunlar,
    this.gunlukMod = false,
  });

  @override
  State<OynaEkrani> createState() => _OynaEkraniState();
}

class _OynaEkraniState extends State<OynaEkrani> {
  static const _oyunPuani = 10;
  static const _seriBonusu = 2;
  static const _yanlisCeza = 5;
  static const _ipucuMaliyeti = 3;
  static const _ipucuCoinMaliyeti = 20;
  static const _maxArdisikYanlis = 3;
  static const _beklemeSuresi = 3;
  static const _griFiltre = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  final _tahmin = TextEditingController();
  late Kullanici _kullanici;
  List<Oyun> _oyunlar = [];
  bool _yukleniyor = true;
  String? _hata;
  Oyun? _aktif;
  bool? _dogru; // null: henüz cevaplanmadı
  int _sonKazanilanPuan = 0;
  int _sonSeriBonusu = 0;
  String? _yanlisMesaj;
  bool _yakinTahmin = false;
  bool _tekrarModu = false;
  String? _kapakUrl;
  bool _kapakYukleniyor = false;
  int _ardisikYanlis = 0;
  int _buTurYanlis = 0;
  int _ipucuSeviyesi = 0; // 0: yok, 1: maskeli başlık, 2: bulanık kapak
  int _seri = 0;
  int _beklemeSaniye = 0;
  Timer? _beklemeTimer;

  // Sansürlü metin önbelleği (her build/sayaç tikinde RegExp tekrar çalışmaz)
  String _gizliMetinCache = '';
  String _cacheAnahtar = '';

  // Bu turda denenen yanlış tahminler (tekrar denemede puan düşmez)
  final List<({String ham, String norm, int yuzde, bool yakin})>
      _denenenTahminler = [];

  bool get _beklemede => _beklemeSaniye > 0;
  bool get _dilEnglish => AppSettings.localeCode.value == 'en';

  @override
  void initState() {
    super.initState();
    _kullanici = widget.kullanici;
    _ilkYukleme();
  }

  Future<void> _ilkYukleme() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      if (widget.gunlukMod) {
        Oyun? gunlukOyun = widget.baslangicOyunu;
        if (gunlukOyun == null) {
          final sonuclar = await Future.wait([
            widget.depo.gunlukOyunlar(),
            widget.depo.kullaniciGetir(widget.kullanici.uid),
          ]);
          if (!mounted) return;
          final gunlukHavuz = sonuclar[0] as List<Oyun>;
          final guncel = sonuclar[1] as Kullanici?;
          if (guncel != null) _kullanici = guncel;
          gunlukOyun = GunlukOyunServisi.gununOyunuSec(
            gunlukHavuz,
            DateTime.now(),
          );
        }
        if (!mounted) return;
        if (gunlukOyun == null) {
          setState(() {
            _hata = AppSettings.t(
              'Henüz günlük oyun havuzuna oyun eklenmemiş. Admin panelinden Günlük Oyunlar sekmesine oyun ekleyebilirsiniz.',
              'No daily games added yet. Add games in Admin Panel → Daily Games.',
            );
            _yukleniyor = false;
          });
          return;
        }
        _oyunlar = [gunlukOyun];
        setState(() => _yukleniyor = false);
        _turuBaslat(gunlukOyun);
        return;
      }

      final hazir = widget.oncedenYuklenenOyunlar;
      if (hazir != null && hazir.isNotEmpty) {
        _oyunlar = hazir.where((o) => o.ozet.isNotEmpty).toList();
      } else {
        final sonuclar = await Future.wait([
          widget.depo.oyunlar(),
          widget.depo.kullaniciGetir(widget.kullanici.uid),
        ]);
        if (!mounted) return;
        final tumOyunlar = sonuclar[0] as List<Oyun>;
        final guncel = sonuclar[1] as Kullanici?;
        _kullanici = guncel ?? widget.kullanici;
        _oyunlar = tumOyunlar.where((o) => o.ozet.isNotEmpty).toList();
      }

      if (!mounted) return;
      setState(() => _yukleniyor = false);

      if (widget.baslangicOyunu != null) {
        final secili = _oyunlar
            .where((o) => o.id == widget.baslangicOyunu!.id)
            .firstOrNull;
        _tekrarModu =
            secili != null && _kullanici.cozulenOyunlar.contains(secili.id);
        _turuBaslat(secili);
      } else {
        _yeniTur();
      }
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      setState(() {
        _hata = e.mesaj;
        _yukleniyor = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hata = AppSettings.t(
          'Oyun yüklenemedi. İnternet bağlantınızı kontrol edin.',
          'Failed to load game. Please check your internet connection.',
        );
        _yukleniyor = false;
      });
    }
  }

  @override
  void dispose() {
    _beklemeTimer?.cancel();
    _tahmin.dispose();
    super.dispose();
  }

  List<Oyun> get _kalanOyunlar {
    if (_tekrarModu) return _oyunlar;
    return _oyunlar
        .where((o) => !_kullanici.cozulenOyunlar.contains(o.id))
        .toList();
  }

  void _yeniTur() {
    if (widget.gunlukMod) {
      Navigator.pop(context);
      return;
    }

    if (_tekrarModu && widget.baslangicOyunu != null) {
      Navigator.pop(context);
      return;
    }

    final kalan = _kalanOyunlar;
    if (kalan.isEmpty) {
      if (widget.baslangicOyunu != null) {
        Navigator.pop(context);
        return;
      }
      _turuBaslat(null);
      return;
    }

    final adaylar = (kalan.length > 1 && _aktif != null)
        ? kalan.where((o) => o.id != _aktif!.id).toList()
        : kalan;
    _turuBaslat(adaylar.first);
  }

  String _acikMetin(Oyun oyun) {
    if (!_dilEnglish) return oyun.ozet;
    if (oyun.ozetEn.isEmpty) return 'English summary not available.';
    return oyun.ozetEn;
  }

  String _gizliMetinAl(Oyun oyun) {
    final anahtar = '${oyun.id}_${_dilEnglish ? 'en' : 'tr'}';
    if (_cacheAnahtar == anahtar && _gizliMetinCache.isNotEmpty) {
      return _gizliMetinCache;
    }
    final sonuc = !_dilEnglish
        ? oyun.gizliOzet
        : (oyun.ozetEn.isEmpty
              ? 'English summary not available.'
              : oyun.gizliMetin(oyun.ozetEn));
    _cacheAnahtar = anahtar;
    _gizliMetinCache = sonuc;
    return sonuc;
  }

  void _turuBaslat(Oyun? secilen) {
    _beklemeTimer?.cancel();
    _cacheAnahtar = '';
    _gizliMetinCache = '';
    _denenenTahminler.clear();
    if (secilen != null) {
      _gizliMetinAl(secilen);
    }

    final oncedenCozuldu =
        secilen != null &&
        ((widget.gunlukMod &&
                _kullanici.sonGunlukTarihi ==
                    GunlukOyunServisi.tarihAnahtari(DateTime.now())) ||
            (!widget.gunlukMod &&
                widget.baslangicOyunu != null &&
                _kullanici.cozulenOyunlar.contains(secilen.id)));

    setState(() {
      _aktif = secilen;
      _dogru = oncedenCozuldu ? true : null;
      _sonKazanilanPuan = 0;
      _sonSeriBonusu = 0;
      _yanlisMesaj = null;
      _yakinTahmin = false;
      _ardisikYanlis = 0;
      _buTurYanlis = 0;
      _ipucuSeviyesi = 0;
      _beklemeSaniye = 0;
      _tahmin.clear();
      _kapakUrl = (secilen != null && secilen.kapakUrl.isNotEmpty)
          ? secilen.kapakUrl
          : null;
      _kapakYukleniyor = secilen != null && secilen.kapakUrl.isEmpty;
    });

    if (secilen != null && secilen.kapakUrl.isEmpty) {
      _kapakHazirla(secilen);
    }
  }

  Future<void> _kapakHazirla(Oyun oyun) async {
    final url = await WikiServisi.kapakGetir(oyun.ad, yil: oyun.yil);
    if (!mounted) return;
    if (url != null && url.isNotEmpty) {
      final guncel = oyun.copyWith(kapakUrl: url);
      final idx = _oyunlar.indexWhere((o) => o.id == oyun.id);
      if (idx != -1) {
        _oyunlar[idx] = guncel;
      }
      if (_kullanici.admin) {
        try {
          await widget.depo.oyunGuncelle(guncel);
        } on DepoHatasi {
          // Kapak kaydı başarısız olsa da ekranda gösterilir.
        }
      }
      if (!mounted) return;
    }
    if (_aktif?.id != oyun.id) return;
    setState(() {
      _kapakUrl = url;
      _kapakYukleniyor = false;
    });
  }

  // Büyük/küçük harf, Türkçe karakterler, noktalama ve Roma/Arap rakamlarını normalize eder
  String _norm(String s) {
    final temiz = s
        .trim()
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('Ş', 's')
        .replaceAll('ş', 's')
        .replaceAll('Ğ', 'g')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('Ö', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'c')
        .replaceAll('ç', 'c')
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');

    if (temiz.isEmpty) return '';
    return temiz
        .split(' ')
        .map((w) => _romaSayilari[w] ?? w)
        .join(' ');
  }

  List<String> _hedefVaryantlari(String hedef) {
    final varyantlar = <String>{};
    void ekle(String s) {
      final n = _norm(s);
      if (n.isNotEmpty) varyantlar.add(n);
      if (n.startsWith('the ') && n.length > 5) {
        varyantlar.add(n.substring(4));
      }
    }

    final parantezsiz = hedef.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
    ekle(hedef);
    ekle(parantezsiz);

    final ikiNokta = parantezsiz.indexOf(':');
    if (ikiNokta > 0) {
      final anaAd = parantezsiz.substring(0, ikiNokta).trim();
      if (_norm(anaAd).length >= 4) {
        ekle(anaAd);
      }
    }
    return varyantlar.toList();
  }

  bool _tahminEslesirMi(String tahmin, String hedef) {
    final nt = _norm(tahmin);
    if (nt.isEmpty) return false;
    final ntThesiz =
        (nt.startsWith('the ') && nt.length > 5) ? nt.substring(4) : nt;
    final ntBosluksuz = nt.replaceAll(' ', '');
    final ntThesizBosluksuz = ntThesiz.replaceAll(' ', '');

    for (final v in _hedefVaryantlari(hedef)) {
      final vBosluksuz = v.replaceAll(' ', '');
      if (nt == v ||
          ntThesiz == v ||
          ntBosluksuz == vBosluksuz ||
          ntThesizBosluksuz == vBosluksuz) {
        return true;
      }
    }
    return false;
  }

  double _benzerlikOrani(String tahmin, String hedef) {
    var enYuksek = 0.0;
    for (final v in _hedefVaryantlari(hedef)) {
      final skor = _tekBenzerlik(tahmin, v);
      if (skor > enYuksek) enYuksek = skor;
    }
    return enYuksek;
  }

  double _tekBenzerlik(String tahmin, String nh) {
    final nt = _norm(tahmin);
    if (nt.isEmpty || nh.isEmpty) return 0;
    if (nt == nh) return 1;

    final maxLen = nt.length > nh.length ? nt.length : nh.length;
    final charSim = 1.0 - (_levenshtein(nt, nh) / maxLen);

    const kucukBaglaclar = {'the', 'of', 'and', 'a', 'an', 've', 'ile'};
    final sayiDeseni = RegExp(r'^\d+$');
    final tTokens = nt
        .split(' ')
        .where(
          (w) =>
              w.isNotEmpty &&
              !kucukBaglaclar.contains(w) &&
              !sayiDeseni.hasMatch(w),
        )
        .toList();
    final hTokens = nh
        .split(' ')
        .where(
          (w) =>
              w.isNotEmpty &&
              !kucukBaglaclar.contains(w) &&
              !sayiDeseni.hasMatch(w),
        )
        .toList();

    var tokenSim = 0.0;
    if (tTokens.isNotEmpty && hTokens.isNotEmpty) {
      var eslesen = 0;
      for (final tw in tTokens) {
        final varMi = hTokens.any(
          (hw) => hw == tw || (tw.length >= 4 && _levenshtein(tw, hw) <= 1),
        );
        if (varMi) eslesen++;
      }
      if (eslesen > 0) {
        final dice = (2 * eslesen) / (tTokens.length + hTokens.length);
        final kapsama = eslesen / tTokens.length;
        final uzunEslesme = tTokens.any(
          (tw) => tw.length >= 4 && hTokens.contains(tw),
        );
        tokenSim = kapsama == 1.0 && uzunEslesme && dice < 0.65 ? 0.65 : dice;
      }
    }

    // Hiç ortak gerçek kelime yoksa (ör. sadece sondaki "2" tutuyorsa) karakter benzerliğini sıkı tut
    if (tokenSim == 0.0 && charSim < 0.65) {
      return charSim * 0.5;
    }

    return charSim > tokenSim ? charSim : tokenSim;
  }

  int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (j) => j);
    for (var i = 1; i <= a.length; i++) {
      final curr = List<int>.filled(b.length + 1, 0);
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final maliyet = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final sil = prev[j] + 1;
        final ekle = curr[j - 1] + 1;
        final degistir = prev[j - 1] + maliyet;
        var minVal = sil < ekle ? sil : ekle;
        if (degistir < minVal) minVal = degistir;
        curr[j] = minVal;
      }
      prev = curr;
    }
    return prev[b.length];
  }

  String _maskeliBaslik(String ad) {
    final kelimeler = ad.trim().split(RegExp(r'\s+'));
    return kelimeler
        .map((kelime) {
          if (kelime.isEmpty) return '';
          if (RegExp(r'^\d+$').hasMatch(kelime)) return kelime;
          final chars = kelime.characters.toList();
          if (chars.length == 1) return chars.first;
          final buf = StringBuffer(chars.first);
          for (var i = 1; i < chars.length; i++) {
            final c = chars[i];
            if (RegExp(r'[\p{L}]', unicode: true).hasMatch(c)) {
              buf.write('_');
            } else {
              buf.write(c);
            }
          }
          return buf.toString();
        })
        .join('  ');
  }

  Future<void> _coinCuzdanAc() async {
    await showCoinCuzdanSheet(
      context: context,
      depo: widget.depo,
      kullanici: _kullanici,
      onKullaniciDegisti: (guncel) {
        if (!mounted) return;
        setState(() => _kullanici = guncel);
      },
    );
  }

  Future<void> _ipucuSecenekleriAc() async {
    if (_aktif == null || _dogru != null || _ipucuSeviyesi >= 2) return;
    final tekrarMi = _kullanici.cozulenOyunlar.contains(_aktif!.id);
    if (tekrarMi) {
      setState(() => _ipucuSeviyesi++);
      return;
    }

    final secim = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        final yeterCoin = _kullanici.coin >= _ipucuCoinMaliyeti;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.gold, AppTheme.cyanGlow],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _ipucuSeviyesi == 0
                    ? AppSettings.t(
                        '1. İpucu: Maskeli Oyun Adı',
                        'Hint 1: Masked Game Title',
                      )
                    : AppSettings.t(
                        '2. İpucu: Bulanık Kapak Görseli',
                        'Hint 2: Blurred Cover Image',
                      ),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                AppSettings.t(
                  'Mevcut bakiyen: ${_kullanici.coin} Coin • ${_kullanici.puan} Puan',
                  'Current balance: ${_kullanici.coin} Coins • ${_kullanici.puan} Score',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: yeterCoin
                    ? () => Navigator.of(ctx).pop('coin')
                    : () => Navigator.of(ctx).pop('cuzdan'),
                icon: const Icon(Icons.monetization_on_rounded),
                label: Text(
                  yeterCoin
                      ? AppSettings.t(
                          '$_ipucuCoinMaliyeti Coin ile Bedava Aç (Puan Düşmez)',
                          'Unlock Free with $_ipucuCoinMaliyeti Coins (No Score Loss)',
                        )
                      : AppSettings.t(
                          'Yetersiz Coin ($_ipucuCoinMaliyeti Gerekli) — Bakiye Yükle',
                          'Not Enough Coins ($_ipucuCoinMaliyeti Needed) — Open Wallet',
                        ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(ctx).pop('puan'),
                icon: const Icon(
                  Icons.emoji_events_rounded,
                  color: AppTheme.goldRich,
                ),
                label: Text(
                  AppSettings.t(
                    '$_ipucuMaliyeti Puan ile Aç',
                    'Unlock with $_ipucuMaliyeti Score',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || secim == null) return;
    if (secim == 'cuzdan') {
      await _coinCuzdanAc();
      return;
    }
    await _ipucuKullan(coinIle: secim == 'coin');
  }

  Future<void> _ipucuKullan({required bool coinIle}) async {
    if (_aktif == null || _dogru != null || _ipucuSeviyesi >= 2) return;
    final yeniSeviye = _ipucuSeviyesi + 1;

    if (coinIle) {
      try {
        final yeniBakiye = await widget.depo.coinDegistir(
          _kullanici.uid,
          -_ipucuCoinMaliyeti,
        );
        if (!mounted) return;
        _kullanici = _kullanici.copyWith(coin: yeniBakiye);
      } on DepoHatasi catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.mesaj)));
        return;
      }
    } else if (_kullanici.puan > 0) {
      try {
        await widget.depo.puanDus(_kullanici.uid, _ipucuMaliyeti);
      } on DepoHatasi {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppSettings.t(
                'İpucu açılamadı, tekrar deneyin',
                'Could not unlock hint, please try again',
              ),
            ),
          ),
        );
        return;
      }
      if (!mounted) return;
      _kullanici = _kullanici.copyWith(
        puan: (_kullanici.puan - _ipucuMaliyeti).clamp(0, 1 << 30),
      );
    }

    SesServisi.ipucuCal();
    setState(() {
      _ipucuSeviyesi = yeniSeviye;
    });
  }

  void _beklemeBaslat() {
    _beklemeTimer?.cancel();
    setState(() => _beklemeSaniye = _beklemeSuresi);
    _beklemeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_beklemeSaniye <= 1) {
        timer.cancel();
        setState(() {
          _beklemeSaniye = 0;
          _ardisikYanlis = 0;
        });
      } else {
        setState(() => _beklemeSaniye--);
      }
    });
  }

  Future<void> _kontrolEt() async {
    final hamTahmin = _tahmin.text.trim();
    if (_aktif == null || hamTahmin.isEmpty || _beklemede) return;
    final aktif = _aktif!;

    final dogru = _tahminEslesirMi(hamTahmin, aktif.ad);

    if (dogru) {
      _beklemeTimer?.cancel();
      _ardisikYanlis = 0;
      _beklemeSaniye = 0;
      FocusScope.of(context).unfocus();
      SesServisi.dogruCal();

      var kazanilan = 0;
      var bonus = 0;
      if (widget.gunlukMod) {
        try {
          final sonuc = await widget.depo.gunlukOyunuTamamla(
            _kullanici.uid,
            puan: 12,
          );
          if (!mounted) return;
          if (!sonuc.zatenTamamlandi) {
            kazanilan = 12;
          }
          _kullanici = _kullanici.copyWith(
            puan: sonuc.yeniPuan,
            sonGunlukTarihi: GunlukOyunServisi.tarihAnahtari(DateTime.now()),
            gunlukSeri: sonuc.gunlukSeri,
          );
        } on DepoHatasi {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppSettings.t(
                  'İşlem kaydedilemedi, tekrar deneyin',
                  'Could not save progress, please try again',
                ),
              ),
            ),
          );
          return;
        }
      } else if (!_kullanici.cozulenOyunlar.contains(aktif.id)) {
        final hatasiz = _buTurYanlis == 0 && _ipucuSeviyesi == 0;
        if (hatasiz) {
          _seri++;
          if (_seri >= 2) bonus = _seriBonusu;
        } else {
          _seri = 0;
        }
        kazanilan = _oyunPuani + bonus;
        try {
          await widget.depo.oyunuCoz(_kullanici.uid, aktif.id, kazanilan);
        } on DepoHatasi {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppSettings.t(
                  'İşlem kaydedilemedi, tekrar deneyin',
                  'Could not save progress, please try again',
                ),
              ),
            ),
          );
          return;
        }
        if (!mounted) return;
        _kullanici = _kullanici.copyWith(
          puan: _kullanici.puan + kazanilan,
          cozulenOyunlar: [..._kullanici.cozulenOyunlar, aktif.id],
        );
      }

      setState(() {
        _dogru = true;
        _sonKazanilanPuan = kazanilan;
        _sonSeriBonusu = bonus;
        _yanlisMesaj = null;
        _yakinTahmin = false;
      });
      return;
    }

    // Aynı yanlış tahmini tekrar girerse puan düşürmeden uyar
    final normTahmin = _norm(hamTahmin);
    if (_denenenTahminler.any((t) => t.norm == normTahmin)) {
      setState(() {
        _yakinTahmin = true;
        _yanlisMesaj = AppSettings.t(
          'Bu tahmini zaten denedin, puan düşülmedi!',
          'You already tried this guess, no points deducted!',
        );
      });
      return;
    }

    // Yanlış tahminde seri sıfırlanır, puandan kırar (en az 0) ve benzerliği bildirir
    SesServisi.yanlisCal();
    _seri = 0;
    _buTurYanlis++;
    final puanOnce = _kullanici.puan;
    final yeniPuan = (puanOnce - _yanlisCeza).clamp(0, 1 << 30);
    if (puanOnce > 0) {
      try {
        await widget.depo.puanDus(_kullanici.uid, _yanlisCeza);
      } on DepoHatasi {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppSettings.t(
                'İşlem kaydedilemedi, tekrar deneyin',
                'Could not save score, please try again',
              ),
            ),
          ),
        );
        return;
      }
      if (!mounted) return;
      _kullanici = _kullanici.copyWith(puan: yeniPuan);
    }
    final kirilan = puanOnce - _kullanici.puan;

    final benzerlik = _benzerlikOrani(hamTahmin, aktif.ad);
    final yuzde = (benzerlik * 100).round().clamp(0, 99);
    final yakin = benzerlik >= 0.62 && normTahmin.length >= 3;
    final cezaMetni = kirilan > 0
        ? AppSettings.t(
            '-$kirilan puan (Kalan: ${_kullanici.puan})',
            '-$kirilan score (Remaining: ${_kullanici.puan})',
          )
        : AppSettings.t('Puan: 0', 'Score: 0');

    _denenenTahminler.insert(0, (
      ham: hamTahmin,
      norm: normTahmin,
      yuzde: yuzde,
      yakin: yakin,
    ));
    _tahmin.clear();

    _ardisikYanlis++;
    setState(() {
      _dogru = null;
      _yakinTahmin = yakin;
      _yanlisMesaj = yakin
          ? AppSettings.t(
              'Yaklaştın! (%$yuzde benzerlik) · $cezaMetni',
              'Close guess! (%$yuzde similarity) · $cezaMetni',
            )
          : AppSettings.t(
              'Yanlış tahmin! · $cezaMetni',
              'Wrong guess! · $cezaMetni',
            );
    });
    if (_ardisikYanlis >= _maxArdisikYanlis) {
      _beklemeBaslat();
    }
  }

  Widget _hikayeMetniWidget(BuildContext context, bool acik) {
    final aktif = _aktif;
    if (aktif == null) return const SizedBox.shrink();
    final baseStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
      height: 1.65,
    );

    if (acik) {
      return Text(_acikMetin(aktif), style: baseStyle);
    }

    final metin = _gizliMetinAl(aktif);
    final parcalar = metin.split('[?]');
    if (parcalar.length == 1) {
      return Text(metin, style: baseStyle);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spans = <InlineSpan>[];
    for (var i = 0; i < parcalar.length; i++) {
      if (parcalar[i].isNotEmpty) {
        spans.add(TextSpan(text: parcalar[i]));
      }
      if (i < parcalar.length - 1) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.indigoMid : AppTheme.indigoDeep,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppTheme.gold.withValues(alpha: 0.8),
                  width: 1,
                ),
              ),
              child: const Text(
                '?',
                style: TextStyle(
                  color: AppTheme.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
            ),
          ),
        );
      }
    }

    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }

  Widget _kapakAlani({bool bulanik = false}) {
    if (_kapakYukleniyor && _kapakUrl == null) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_kapakUrl != null && _kapakUrl!.isNotEmpty) {
      Widget resim = Image.network(
        _kapakUrl!,
        headers: kIsWeb ? null : WikiServisi.headers,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (context, error, stackTrace) => _kapakYokKutusu(),
      );

      if (bulanik) {
        resim = ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
          child: resim,
        );
      }

      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.shadow
                  .withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: bulanik ? 180 : 260),
            child: resim,
          ),
        ),
      );
    }

    return _kapakYokKutusu();
  }

  Widget _kapakYokKutusu() {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: 160,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.videogame_asset_rounded,
            size: 48,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            AppSettings.t(
              'Kapak fotoğrafı bulunamadı',
              'Cover image not found',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _sonucKatmani() {
    final colorScheme = Theme.of(context).colorScheme;
    final mesaj = _sonKazanilanPuan > 0
        ? (_sonSeriBonusu > 0
              ? AppSettings.t(
                  'Doğru bildin! +$_sonKazanilanPuan puan (🔥 $_seri Seri +$_sonSeriBonusu Bonus)',
                  'Correct! +$_sonKazanilanPuan score (🔥 $_seri Streak +$_sonSeriBonusu Bonus)',
                )
              : AppSettings.t(
                  'Doğru bildin! +$_sonKazanilanPuan puan',
                  'Correct! +$_sonKazanilanPuan score',
                ))
        : AppSettings.t(
            'Doğru bildin! (Daha önce çözüldü)',
            'Correct! (Already solved)',
          );

    return Positioned.fill(
      child: Container(
        color: colorScheme.scrim.withValues(alpha: 0.55),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              builder: (context, t, child) => Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.scale(scale: 0.9 + 0.1 * t, child: child),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Card(
                  elevation: 12,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 5,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.gold, AppTheme.cyanGlow],
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _kapakAlani(),
                        const SizedBox(height: 16),
                        Text(
                          _aktif!.ad,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.tertiary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: colorScheme.tertiary,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(mesaj, textAlign: TextAlign.center),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxHeight: 140),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: SingleChildScrollView(
                            child: Text(
                              _acikMetin(_aktif!),
                              style: const TextStyle(fontSize: 13, height: 1.4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              SesServisi.tikla();
                              final asamaIndex = _aktif == null
                                  ? -1
                                  : _oyunlar.indexWhere(
                                      (o) => o.id == _aktif!.id,
                                    );
                              final metin = SkorPaylasim.metinOlustur(
                                yanlisSayisi: _buTurYanlis,
                                ipucuSayisi: _ipucuSeviyesi,
                                seri: widget.gunlukMod
                                    ? _kullanici.gunlukSeri
                                    : _seri,
                                ingilizce: _dilEnglish,
                                gunlukMod: widget.gunlukMod,
                                asamaNo: asamaIndex >= 0
                                    ? asamaIndex + 1
                                    : null,
                              );
                              await Clipboard.setData(
                                ClipboardData(text: metin),
                              );
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    AppSettings.t(
                                      'Spoiler\'sız skor kartı kopyalandı!',
                                      'Spoiler-free score card copied!',
                                    ),
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.share_rounded),
                            label: Text(
                              AppSettings.t('Skoru Paylaş', 'Share Score'),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _yeniTur,
                            child: Text(
                              widget.gunlukMod
                                  ? AppSettings.t(
                                      'Ana Menüye Dön',
                                      'Back to Main Menu',
                                    )
                                  : (_tekrarModu &&
                                            widget.baslangicOyunu != null) ||
                                        (_kalanOyunlar.isEmpty &&
                                            widget.baslangicOyunu != null)
                                  ? AppSettings.t(
                                      'Aşamalara Dön',
                                      'Back to Stages',
                                    )
                                  : AppSettings.t('Sonraki oyun', 'Next game'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bosDurum() {
    if (_oyunlar.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            AppSettings.t(
              'Oynanacak oyun yok. Önce Oyun Yönetimi\'nden özeti çekilmiş bir oyun ekleyin.',
              'No games to play. First add a game with a fetched summary from Game Management.',
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events, size: 72, color: Colors.amber),
              const SizedBox(height: 16),
              Text(
                AppSettings.t(
                  'Tebrikler! Tüm oyunları çözdün.',
                  'Congratulations! You solved all games.',
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                AppSettings.t(
                  'Toplam Puan: ${_kullanici.puan}',
                  'Total Score: ${_kullanici.puan}',
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    _tekrarModu = true;
                    _yeniTur();
                  },
                  child: Text(AppSettings.t('Tekrar Oyna', 'Play Again')),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    AppSettings.t('Ana Menüye Dön', 'Back to Main Menu'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_yukleniyor) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_hata != null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(AppSettings.t('Tahmin Et', 'Submit Guess')),
          centerTitle: true,
        ),
        body: ErrorRetryView(message: _hata!, onRetry: _ilkYukleme),
      );
    }

    final cevaplandi = _dogru != null;
    final dogruIseAcik = _dogru == true;
    final kategori = (_aktif?.tur.trim().isNotEmpty ?? false)
        ? _aktif!.tur.trim()
        : AppSettings.t('Belirtilmemiş', 'Unspecified');
    final colorScheme = Theme.of(context).colorScheme;

    final oyunIcerigi = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_aktif != null) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          avatar: const Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: AppTheme.goldRich,
                          ),
                          label: Text(
                            AppSettings.t(
                              'Çıkış Yılı: ${_aktif!.yil}',
                              'Release Year: ${_aktif!.yil}',
                            ),
                          ),
                        ),
                        Chip(
                          avatar: const Icon(
                            Icons.category_rounded,
                            size: 16,
                            color: AppTheme.goldRich,
                          ),
                          label: Text(
                            AppSettings.t(
                              'Kategori: $kategori',
                              'Category: ${_turIngilizce(kategori)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_ipucuSeviyesi >= 1) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.goldRich.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.lightbulb_rounded,
                              size: 18,
                              color: AppTheme.goldRich,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _maskeliBaslik(_aktif!.ad),
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      color: colorScheme.onPrimaryContainer,
                                      letterSpacing: 1.2,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_ipucuSeviyesi >= 2) ...[
                      const SizedBox(height: 12),
                      Center(child: _kapakAlani(bulanik: true)),
                    ],
                    const Divider(height: 24),
                  ],
                  _hikayeMetniWidget(context, dogruIseAcik),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _tahmin,
              enabled: !cevaplandi && !_beklemede,
              maxLength: 50,
              inputFormatters: [LengthLimitingTextInputFormatter(50)],
              onSubmitted: (_) => _kontrolEt(),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.sports_esports_outlined),
                labelText: AppSettings.t('Oyunun adı', 'Game name'),
              ),
            ),
            if (_beklemede && !cevaplandi) ...[
              const SizedBox(height: 10),
              AnswerFeedback(
                isClose: false,
                message: AppSettings.t(
                  'Çok fazla yanlış tahmin. $_beklemeSaniye sn bekleyin.',
                  'Too many wrong guesses. Wait ${_beklemeSaniye}s.',
                ),
              ),
            ] else if (_yanlisMesaj != null && !cevaplandi) ...[
              const SizedBox(height: 10),
              AnswerFeedback(isClose: _yakinTahmin, message: _yanlisMesaj!),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: (cevaplandi || _beklemede) ? null : _kontrolEt,
                    child: Text(
                      _beklemede
                          ? AppSettings.t(
                              'Bekleyin ($_beklemeSaniye sn)',
                              'Wait (${_beklemeSaniye}s)',
                            )
                          : AppSettings.t('Tahmin Et', 'Submit Guess'),
                    ),
                  ),
                ),
                if (!cevaplandi && _ipucuSeviyesi < 2) ...[
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(112, 54),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: _ipucuSecenekleriAc,
                    icon: const Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 20,
                      color: AppTheme.goldRich,
                    ),
                    label: Text(
                      _ipucuSeviyesi == 0
                          ? AppSettings.t('İpucu', 'Hint')
                          : AppSettings.t('Kapak', 'Cover'),
                    ),
                  ),
                ],
              ],
            ),
            if (_denenenTahminler.isNotEmpty && !cevaplandi) ...[
              const SizedBox(height: 16),
              Text(
                AppSettings.t('Denenen Tahminler', 'Previous Guesses'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in _denenenTahminler)
                    Chip(
                      avatar: Icon(
                        t.yakin
                            ? Icons.tips_and_updates_rounded
                            : Icons.close_rounded,
                        size: 15,
                        color: t.yakin ? AppTheme.amber : AppTheme.error,
                      ),
                      label: Text('${t.ham} · %${t.yuzde}'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    final asamaIndex = _aktif == null
        ? -1
        : _oyunlar.indexWhere((o) => o.id == _aktif!.id);
    final baslik = widget.gunlukMod
        ? AppSettings.t('Günün Oyunu', 'Daily Challenge')
        : asamaIndex >= 0
        ? '${asamaIndex + 1}. ${AppSettings.t('Oyun', 'Game')}'
        : AppSettings.t('Tahmin Et', 'Submit Guess');

    return Scaffold(
      appBar: AppBar(
        title: Text(baslik),
        centerTitle: true,
        actions: [
          if (_seri >= 2)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(
                avatar: const Icon(
                  Icons.local_fire_department_rounded,
                  size: 16,
                  color: AppTheme.amber,
                ),
                label: Text('$_seri'),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ActionChip(
              avatar: const Icon(
                Icons.monetization_on_rounded,
                size: 17,
                color: AppTheme.gold,
              ),
              label: Text('${_kullanici.coin}'),
              tooltip: AppSettings.t('Coin Bakiyesi', 'Coin Balance'),
              onPressed: _coinCuzdanAc,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Chip(
              avatar: const Icon(
                Icons.emoji_events_rounded,
                size: 17,
                color: AppTheme.goldRich,
              ),
              label: Text('${_kullanici.puan}'),
            ),
          ),
        ],
      ),
      body: _aktif == null
          ? _bosDurum()
          : Stack(
              children: [
                IgnorePointer(
                  ignoring: cevaplandi,
                  child: cevaplandi
                      ? ColorFiltered(
                          colorFilter: _griFiltre,
                          child: oyunIcerigi,
                        )
                      : oyunIcerigi,
                ),
                if (cevaplandi) _sonucKatmani(),
              ],
            ),
    );
  }
}
