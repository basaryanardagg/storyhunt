import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class WikiBilgi {
  final String ozet;
  final String? kapakUrl;

  const WikiBilgi({required this.ozet, this.kapakUrl});
}

class WikiServisi {
  static const Map<String, String> headers = {
    'User-Agent': 'OyunSahnesiOdevi/1.0 (ogrenci projesi)',
  };

  static Map<String, String> get _apiHeaders =>
      kIsWeb ? const <String, String>{} : headers;

  // Önce Türkçe Vikipedi'de oyunun hikâye/konu bölümünü arar.
  // Türkçe sayfada hikâye bölümü yoksa (ör. Resident Evil) veya madde yoksa
  // İngilizce Vikipedi'den hikâyeyi bulup Türkçeye çevirir.
  static Future<WikiBilgi?> bilgiGetir(
    String baslik, {
    int? yil,
    String dil = 'tr',
  }) async {
    if (dil == 'en') {
      return _ingilizceModu(baslik, yil: yil);
    }
    final uri = Uri.https('tr.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'prop': 'extracts|pageimages|langlinks',
      'explaintext': '1',
      'piprop': 'thumbnail|original',
      'pithumbsize': '600',
      'pilicense': 'any',
      'lllang': 'en',
      'redirects': '1',
      'format': 'json',
      'titles': baslik,
    });

    String? trGiris;
    String? trResim;
    String enBaslik = baslik;

    try {
      final yanit = await http.get(uri, headers: _apiHeaders);
      if (yanit.statusCode == 200) {
        final veri = jsonDecode(yanit.body);
        final sayfalar = veri['query']['pages'] as Map<String, dynamic>;
        final sayfa = sayfalar.values.first as Map<String, dynamic>;

        if (!sayfa.containsKey('missing')) {
          enBaslik = _enBaslikAl(sayfa) ?? baslik;
          trResim = _sayfadanResimAl(sayfa);

          final metin = (sayfa['extract'] as String?)?.trim();
          if (metin != null && metin.isNotEmpty) {
            final trHikaye = _bolumCek(metin);
            if (trHikaye != null && trHikaye.isNotEmpty) {
              final kapakUrl =
                  await _enKapakGetir(enBaslik, yil: yil) ??
                  trResim ??
                  await _infoboxResimGetir('tr.wikipedia.org', baslik);
              return WikiBilgi(ozet: _kisalt(trHikaye), kapakUrl: kapakUrl);
            }
            trGiris = _girisCek(metin);
          }
        }
      }
    } catch (_) {
      return null;
    }

    // Türkçe hikâye bölümü bulunamadıysa İngilizce Vikipedi'den çekip çevir.
    final enSonuc = await _ingilizcedenOzetVeKapak(enBaslik, yil: yil);
    if (enSonuc != null) {
      final kapak =
          enSonuc.kapakUrl ??
          await _enKapakGetir(enBaslik, yil: yil) ??
          trResim ??
          await _infoboxResimGetir('tr.wikipedia.org', baslik);
      return WikiBilgi(ozet: enSonuc.ozet, kapakUrl: kapak);
    }

    if (trGiris != null && trGiris.isNotEmpty) {
      final kapak =
          await _enKapakGetir(enBaslik, yil: yil) ??
          trResim ??
          await _infoboxResimGetir('tr.wikipedia.org', baslik);
      return WikiBilgi(ozet: _kisalt(trGiris), kapakUrl: kapak);
    }

    return null;
  }

  static Future<WikiBilgi?> _ingilizceModu(String baslik, {int? yil}) async {
    final enBaslik = await _trdenEnBaslik(baslik) ?? baslik;
    final sonuc = await _ingilizcedenOzetVeKapak(
      enBaslik,
      yil: yil,
      cevir: false,
    );
    if (sonuc == null) return null;
    final kapak = sonuc.kapakUrl ?? await _enKapakGetir(enBaslik, yil: yil);
    return WikiBilgi(ozet: sonuc.ozet, kapakUrl: kapak);
  }

  static Future<String?> _trdenEnBaslik(String baslik) async {
    final uri = Uri.https('tr.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'prop': 'langlinks',
      'lllang': 'en',
      'redirects': '1',
      'format': 'json',
      'titles': baslik,
    });

    try {
      final yanit = await http.get(uri, headers: _apiHeaders);
      if (yanit.statusCode != 200) return null;
      final veri = jsonDecode(yanit.body);
      final sayfalar = veri['query']['pages'] as Map<String, dynamic>;
      final sayfa = sayfalar.values.first as Map<String, dynamic>;
      if (sayfa.containsKey('missing')) return null;
      return _enBaslikAl(sayfa);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> kapakGetir(String baslik, {int? yil}) async {
    String? enBaslik;
    String? trResim;

    final trUri = Uri.https('tr.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'prop': 'pageimages|langlinks',
      'piprop': 'thumbnail|original',
      'pithumbsize': '600',
      'pilicense': 'any',
      'lllang': 'en',
      'redirects': '1',
      'format': 'json',
      'titles': baslik,
    });

    try {
      final yanit = await http.get(trUri, headers: _apiHeaders);
      if (yanit.statusCode == 200) {
        final veri = jsonDecode(yanit.body);
        final sayfalar = veri['query']['pages'] as Map<String, dynamic>;
        final sayfa = sayfalar.values.first as Map<String, dynamic>;
        if (!sayfa.containsKey('missing')) {
          trResim = _sayfadanResimAl(sayfa);
          enBaslik = _enBaslikAl(sayfa);
        }
      }
    } catch (_) {}

    return await _enKapakGetir(enBaslik ?? baslik, yil: yil) ??
        trResim ??
        await _infoboxResimGetir('tr.wikipedia.org', baslik);
  }

  static Future<WikiBilgi?> _ingilizcedenOzetVeKapak(
    String baslik, {
    int? yil,
    bool cevir = true,
  }) async {
    final adaylar = <Map<String, dynamic>>[];

    final dogrudan = await _enSayfaGetir(baslik);
    if (dogrudan != null) adaylar.add(dogrudan);

    // Doğrudan sayfada "Plot/Story" yoksa (örn. seri sayfasıysa) yıl ve "video game" ile ara
    final dogrudanHikaye = dogrudan == null
        ? null
        : _enBolumCek((dogrudan['extract'] as String?) ?? '');
    if (dogrudanHikaye == null) {
      if (yil != null && yil > 1970) {
        adaylar.addAll(await _enOyunSayfasiAra('$baslik $yil video game'));
      }
      if (adaylar.where((s) {
        final m = (s['extract'] as String?) ?? '';
        return _enBolumCek(m) != null;
      }).isEmpty) {
        adaylar.addAll(await _enOyunSayfasiAra('$baslik video game'));
      }
    }

    Map<String, dynamic>? secilenSayfa;
    String? secilenMetin;

    for (final s in adaylar) {
      final ham = (s['extract'] as String?)?.trim() ?? '';
      if (ham.isEmpty) continue;
      final hikaye = _enBolumCek(ham);
      if (hikaye != null && hikaye.isNotEmpty) {
        secilenSayfa = s;
        secilenMetin = hikaye;
        break;
      }
    }

    if (secilenMetin == null) {
      for (final s in adaylar) {
        final ham = (s['extract'] as String?)?.trim() ?? '';
        final giris = _girisCek(ham);
        if (giris != null && giris.isNotEmpty) {
          secilenSayfa = s;
          secilenMetin = giris;
          break;
        }
      }
    }

    if (secilenSayfa == null || secilenMetin == null) return null;

    final kisaltilmis = _kisalt(secilenMetin);
    final metin = cevir
        ? (await cevirEnTr(kisaltilmis) ?? kisaltilmis)
        : kisaltilmis;
    return WikiBilgi(ozet: metin, kapakUrl: _sayfadanResimAl(secilenSayfa));
  }

  static Future<Map<String, dynamic>?> _enSayfaGetir(String baslik) async {
    final uri = Uri.https('en.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'prop': 'extracts|pageimages',
      'explaintext': '1',
      'piprop': 'thumbnail|original',
      'pithumbsize': '600',
      'pilicense': 'any',
      'redirects': '1',
      'format': 'json',
      'titles': baslik,
    });

    try {
      final yanit = await http.get(uri, headers: _apiHeaders);
      if (yanit.statusCode != 200) return null;
      final veri = jsonDecode(yanit.body);
      final sayfalar = veri['query']['pages'] as Map<String, dynamic>;
      final sayfa = sayfalar.values.first as Map<String, dynamic>;
      if (sayfa.containsKey('missing')) return null;
      return sayfa;
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> _enOyunSayfasiAra(
    String sorgu,
  ) async {
    final uri = Uri.https('en.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'generator': 'search',
      'gsrsearch': sorgu,
      'gsrlimit': '4',
      'prop': 'extracts|pageimages',
      'exlimit': 'max',
      'explaintext': '1',
      'piprop': 'thumbnail|original',
      'pithumbsize': '600',
      'pilicense': 'any',
      'format': 'json',
    });

    try {
      final yanit = await http.get(uri, headers: _apiHeaders);
      if (yanit.statusCode != 200) return const [];
      final veri = jsonDecode(yanit.body);
      final query = veri['query'] as Map<String, dynamic>?;
      final sayfalar = query?['pages'] as Map<String, dynamic>?;
      if (sayfalar == null || sayfalar.isEmpty) return const [];

      final sirali = sayfalar.values.whereType<Map<String, dynamic>>().toList()
        ..sort(
          (a, b) => ((a['index'] as int?) ?? 999).compareTo(
            (b['index'] as int?) ?? 999,
          ),
        );
      return sirali;
    } catch (_) {
      return const [];
    }
  }

  static Future<String?> cevirEnTr(String metin) async {
    final gtx = await _googleCevir(metin);
    if (gtx != null && gtx.isNotEmpty) return gtx;

    final mm = await _myMemoryCevir(metin);
    if (mm != null && mm.isNotEmpty) return mm;
    return null;
  }

  static Future<String?> _googleCevir(String metin) async {
    final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
      'client': 'gtx',
      'sl': 'en',
      'tl': 'tr',
      'dt': 't',
      'q': metin,
    });

    try {
      final yanit = await http.get(uri);
      if (yanit.statusCode != 200) return null;
      final veri = jsonDecode(yanit.body);
      if (veri is! List || veri.isEmpty || veri[0] is! List) return null;
      final parcalar = <String>[];
      for (final satir in veri[0] as List) {
        if (satir is List && satir.isNotEmpty && satir[0] is String) {
          parcalar.add(satir[0] as String);
        }
      }
      final sonuc = parcalar.join('').replaceAll(RegExp(r'\s+'), ' ').trim();
      return sonuc.isEmpty ? null : sonuc;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _myMemoryCevir(String metin) async {
    final parcalar = _parcalaraBol(metin, 420);
    final cevrilenler = <String>[];

    for (final parca in parcalar) {
      final uri = Uri.https('api.mymemory.translated.net', '/get', {
        'q': parca,
        'langpair': 'en|tr',
      });
      try {
        final yanit = await http.get(uri);
        if (yanit.statusCode != 200) return null;
        final veri = jsonDecode(yanit.body) as Map<String, dynamic>;
        final rd = veri['responseData'] as Map<String, dynamic>?;
        final ceviri = (rd?['translatedText'] as String?)?.trim();
        if (ceviri == null || ceviri.isEmpty) return null;
        cevrilenler.add(ceviri);
      } catch (_) {
        return null;
      }
    }

    final sonuc = cevrilenler.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return sonuc.isEmpty ? null : sonuc;
  }

  static List<String> _parcalaraBol(String metin, int maxUzunluk) {
    if (metin.length <= maxUzunluk) return [metin];
    final sonuc = <String>[];
    var bas = 0;
    while (bas < metin.length) {
      var son = bas + maxUzunluk;
      if (son >= metin.length) {
        sonuc.add(metin.substring(bas).trim());
        break;
      }
      final nokta = metin.lastIndexOf('. ', son);
      if (nokta > bas) {
        son = nokta + 1;
      } else {
        final bosluk = metin.lastIndexOf(' ', son);
        if (bosluk > bas) son = bosluk;
      }
      sonuc.add(metin.substring(bas, son).trim());
      bas = son;
    }
    return sonuc.where((s) => s.isNotEmpty).toList();
  }

  static Future<String?> _enKapakGetir(String baslik, {int? yil}) async {
    final dogrudan = await _pageImageGetir('en.wikipedia.org', baslik);
    if (dogrudan != null) return dogrudan;

    if (yil != null && yil > 1970) {
      final yilIle = await _oyunAraKapak(
        'en.wikipedia.org',
        '$baslik $yil video game',
      );
      if (yilIle != null) return yilIle;
    }

    final genel = await _oyunAraKapak('en.wikipedia.org', '$baslik video game');
    if (genel != null) return genel;

    return await _infoboxResimGetir('en.wikipedia.org', baslik);
  }

  static Future<String?> _pageImageGetir(String host, String baslik) async {
    final uri = Uri.https(host, '/w/api.php', {
      'action': 'query',
      'prop': 'pageimages',
      'piprop': 'thumbnail|original',
      'pithumbsize': '600',
      'pilicense': 'any',
      'redirects': '1',
      'format': 'json',
      'titles': baslik,
    });

    try {
      final yanit = await http.get(uri, headers: _apiHeaders);
      if (yanit.statusCode != 200) return null;
      final veri = jsonDecode(yanit.body);
      final sayfalar = veri['query']['pages'] as Map<String, dynamic>;
      final sayfa = sayfalar.values.first as Map<String, dynamic>;
      if (sayfa.containsKey('missing')) return null;
      return _sayfadanResimAl(sayfa);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _oyunAraKapak(String host, String sorgu) async {
    final uri = Uri.https(host, '/w/api.php', {
      'action': 'query',
      'generator': 'search',
      'gsrsearch': sorgu,
      'gsrlimit': '5',
      'prop': 'pageimages',
      'piprop': 'thumbnail|original',
      'pithumbsize': '600',
      'pilicense': 'any',
      'format': 'json',
    });

    try {
      final yanit = await http.get(uri, headers: _apiHeaders);
      if (yanit.statusCode != 200) return null;
      final veri = jsonDecode(yanit.body);
      final query = veri['query'] as Map<String, dynamic>?;
      final sayfalar = query?['pages'] as Map<String, dynamic>?;
      if (sayfalar == null || sayfalar.isEmpty) return null;

      final sirali = sayfalar.values.whereType<Map<String, dynamic>>().toList()
        ..sort(
          (a, b) => ((a['index'] as int?) ?? 999).compareTo(
            (b['index'] as int?) ?? 999,
          ),
        );

      for (final sayfa in sirali) {
        final resim = _sayfadanResimAl(sayfa);
        if (resim != null) return resim;
      }
    } catch (_) {}
    return null;
  }

  static final _imgSrcDeseni = RegExp(r'<img[^>]+src="([^"]+)"');
  static final _ikonDeseni = RegExp(
    r'(OOjs_UI|Symbol_|Flag_of_|Question_book|Edit-|Ambox|Crystal_Clear|Red_pog|Lock-|Video-Game-Controller-Icon|Commons-logo|Wiki_letter)',
    caseSensitive: false,
  );

  static Future<String?> _infoboxResimGetir(String host, String baslik) async {
    final uri = Uri.https(host, '/w/api.php', {
      'action': 'parse',
      'page': baslik,
      'prop': 'text',
      'section': '0',
      'redirects': '1',
      'format': 'json',
    });

    try {
      final yanit = await http.get(uri, headers: _apiHeaders);
      if (yanit.statusCode != 200) return null;
      final veri = jsonDecode(yanit.body);
      final parse = veri['parse'] as Map<String, dynamic>?;
      final text = parse?['text'] as Map<String, dynamic>?;
      final html = text?['*'] as String?;
      if (html == null || html.isEmpty) return null;

      for (final m in _imgSrcDeseni.allMatches(html)) {
        var url = m.group(1)!.replaceAll('&amp;', '&');
        if (url.startsWith('//')) url = 'https:$url';
        if (!url.startsWith('https://')) continue;
        if (_ikonDeseni.hasMatch(url)) continue;
        if (url.toLowerCase().split('?').first.endsWith('.svg')) continue;
        return url;
      }
    } catch (_) {}
    return null;
  }

  static String? _sayfadanResimAl(Map<String, dynamic> sayfa) {
    final thumb = sayfa['thumbnail'] as Map<String, dynamic>?;
    final thumbUrl = thumb?['source'] as String?;
    if (thumbUrl != null && thumbUrl.isNotEmpty) return thumbUrl;

    final orig = sayfa['original'] as Map<String, dynamic>?;
    final origUrl = orig?['source'] as String?;
    if (origUrl != null &&
        origUrl.isNotEmpty &&
        !origUrl.toLowerCase().split('?').first.endsWith('.svg')) {
      return origUrl;
    }
    return null;
  }

  static String? _enBaslikAl(Map<String, dynamic> sayfa) {
    final links = sayfa['langlinks'] as List<dynamic>?;
    if (links == null || links.isEmpty) return null;
    final ilk = links.first as Map<String, dynamic>;
    return (ilk['*'] ?? ilk['title']) as String?;
  }

  // "== Başlık ==" ve "=== Alt başlık ===" satırlarını tanır.
  static final _baslikDeseni = RegExp(r'^(={2,4})\s*([^=]+?)\s*\1$');
  static final _oncelikliAltBaslik = RegExp(
    r'^(konu|olay örgüsü|olay orgusu|hikâye|hikaye|senaryo|tek oyunculu)(\s*\(.*\))?$',
    caseSensitive: false,
  );
  static final _hedefBaslik = RegExp(
    r'^(konu|olay örgüsü|olay orgusu|hikâye|hikaye|özet|ozet|senaryo)(\s*\(.*\))?$',
    caseSensitive: false,
  );
  static final _atlananAltBaslik = RegExp(
    r'(\b(?:son|sonu|sonlar)\b|konum|mekân|mekan|evren|dünya|dunya|karakter|arka plan|tarihçe|tarihce|geçmiş|gecmis|final|epilog|kapanış)',
    caseSensitive: false,
  );

  static final _enOncelikliAltBaslik = RegExp(
    r'^(plot|synopsis|story|storyline|single-player)(\s*\(.*\))?$',
    caseSensitive: false,
  );
  static final _enHedefBaslik = RegExp(
    r'^(plot|synopsis|story|storyline)(\s*\(.*\))?$',
    caseSensitive: false,
  );
  static final _enAtlananAltBaslik = RegExp(
    r'(\b(?:ending|endings|epilogue|aftermath|finale|conclusion)\b|setting|character|background|premise|world|lore|history)',
    caseSensitive: false,
  );
  static final _spoilerCumleDeseni = RegExp(
    r'\b(oyunun sonunda|hik[aâ]yenin sonunda|finalde|finalinde|son sahnede|sonunda kahraman|epilog|at the end of the game|in the ending|the game ends)\b',
    caseSensitive: false,
  );
  static final _cumleBolDeseni = RegExp(
    r'(?<![\s.(][\p{Lu}])(?<=[.!?])\s+(?=[\p{Lu}"\x27(\[])',
    unicode: true,
  );

  static String? _bolumCek(String metin) => _bolumSec(
    metin,
    altOncelik: _oncelikliAltBaslik,
    anaBaslik: _hedefBaslik,
    atlaDeseni: _atlananAltBaslik,
  );

  static String? _enBolumCek(String metin) => _bolumSec(
    metin,
    altOncelik: _enOncelikliAltBaslik,
    anaBaslik: _enHedefBaslik,
    atlaDeseni: _enAtlananAltBaslik,
  );

  static String? _bolumSec(
    String metin, {
    required RegExp altOncelik,
    required RegExp anaBaslik,
    required RegExp atlaDeseni,
  }) {
    final satirlar = metin.split('\n').map((s) => s.trim()).toList();

    for (var i = 0; i < satirlar.length; i++) {
      final m = _baslikDeseni.firstMatch(satirlar[i]);
      if (m != null &&
          m.group(1)!.length == 3 &&
          altOncelik.hasMatch(m.group(2)!.trim())) {
        final parca = _bolumuTopla(satirlar, i, 3, atlaDeseni: atlaDeseni);
        if (parca != null) return parca;
      }
    }

    for (var i = 0; i < satirlar.length; i++) {
      final m = _baslikDeseni.firstMatch(satirlar[i]);
      if (m != null &&
          m.group(1)!.length == 2 &&
          anaBaslik.hasMatch(m.group(2)!.trim())) {
        final parca =
            _bolumuTopla(satirlar, i, 2, atlaDeseni: atlaDeseni) ??
            _bolumuTopla(satirlar, i, 2);
        if (parca != null) return parca;
      }
    }

    return null;
  }

  static String? _bolumuTopla(
    List<String> satirlar,
    int baslikSatiri,
    int seviye, {
    RegExp? atlaDeseni,
  }) {
    final parcalar = <String>[];
    var atla = false;

    for (var i = baslikSatiri + 1; i < satirlar.length; i++) {
      final s = satirlar[i];
      final m = _baslikDeseni.firstMatch(s);
      if (m != null) {
        final yeniSeviye = m.group(1)!.length;
        if (yeniSeviye <= seviye) break;
        atla = atlaDeseni != null && atlaDeseni.hasMatch(m.group(2)!.trim());
        continue;
      }
      if (!atla && s.isNotEmpty) {
        parcalar.add(s);
      }
    }

    if (parcalar.isEmpty) return null;
    return parcalar.join(' ');
  }

  // İlk seviye-2 başlığa kadar olan kısım (giriş bölümü).
  static String? _girisCek(String metin) {
    final satirlar = metin.split('\n');
    final parcalar = <String>[];
    for (final s in satirlar) {
      final t = s.trim();
      if (_baslikDeseni.hasMatch(t)) break;
      if (t.isNotEmpty) parcalar.add(t);
    }
    if (parcalar.isEmpty) return null;
    return parcalar.join(' ');
  }

  // Spoiler vermemek için hikâyenin yalnızca temel giriş kısmını (ilk birkaç cümle) alır,
  // final/son ifadeleri içeren cümleleri ve sonrasını keser.
  static String _kisalt(String metin, {int limit = 580}) {
    final temiz = metin.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (temiz.isEmpty) return temiz;

    final cumleler = temiz.split(_cumleBolDeseni);
    final secilen = <String>[];
    var uzunluk = 0;

    for (final c in cumleler) {
      final cumle = c.trim();
      if (cumle.isEmpty) continue;

      if (secilen.isNotEmpty && _spoilerCumleDeseni.hasMatch(cumle)) {
        break;
      }

      final eklenecekUzunluk =
          uzunluk + (secilen.isEmpty ? 0 : 1) + cumle.length;
      if (secilen.isNotEmpty &&
          (eklenecekUzunluk > limit ||
              (secilen.length >= 3 && uzunluk >= 350))) {
        break;
      }

      if (secilen.isEmpty && cumle.length > limit) {
        final kesim = cumle.substring(0, limit);
        final son = kesim.lastIndexOf('.');
        return son > 0 ? kesim.substring(0, son + 1) : '$kesim...';
      }

      secilen.add(cumle);
      uzunluk = eklenecekUzunluk;
    }

    return secilen.isEmpty ? temiz : secilen.join(' ');
  }
}
