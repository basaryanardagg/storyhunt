class SansurServisi {
  static String _norm(String s) => s
      .trim()
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase();

  static const _atlananKelimeler = <String>{
    // Genel / cümle başı / bağlaçlar
    'bu', 'şu', 'o', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi',
    'sekiz', 'dokuz', 'on', 'ilk', 'ikinci', 'üçüncü', 'son', 'sonra', 'önce',
    'ancak', 'fakat', 'ama', 'ayrıca', 'buna', 'bunun', 'böylece', 'ardından',
    'sırasında', 'için', 'ile', 've', 'veya', 'ya', 'da', 'de', 'daha', 'en',
    'çok', 'bazı', 'birçok', 'tüm', 'her', 'oyun', 'oyunun', 'oyunda', 'oyuna',
    'oyunu', 'oyunlar', 'oyuncular', 'oyuncu', 'hikâye', 'hikaye', 'karakter',
    'karakterler', 'bölüm', 'seri', 'serisi', 'serinin', 'dünya', 'kıta',
    'şehir', 'kasaba', 'eyalet', 'ada', 'adalar', 'evren', 'tek', 'özgür',
    'yeni', 'eski', 'kuzey', 'güney', 'doğu', 'batı', 'orta', 'merkez',
    'insan', 'insanlar', 'kral', 'imparator', 'prenses', 'kraliçe', 'doktor',
    'prof', 'profesör', 'patron', 'patronu', 'kuzen', 'kuzeni', 'arkadaş',
    'yıllar', 'gün', 'gece', 'sabah', 'akşam', 'büyük', 'küçük', 'kayıp',
    'gizli', 'karanlık', 'esrarengiz', 'sahipsiz', 'topraklar', 'ölüm',
    // Gerçek dünya yerleri ve milletler
    'avrupa', 'avrupalı', 'amerika', 'amerikan', 'rus', 'rusya', 'türk',
    'türkiye', 'türkçe', 'ingiliz', 'ingiltere', 'ingilizce', 'japon',
    'japonya', 'alman', 'almanya', 'fransız', 'fransa', 'italyan', 'italya',
    'çin', 'polonya', 'polonyalı', 'slav', 'iskandinav', 'iskandinav-gaels',
    'viking', 'asya', 'afrika', 'new', 'york', 'new york', 'londra', 'tokyo',
    'paris', 'berlin', 'moskova', 'jersey', 'brooklyn', 'manhattan', 'queens',
    'bronx',
    // Aylar / günler / platformlar / kısa kısaltma ve durak kelimeler
    'ocak', 'şubat', 'mart', 'nisan', 'mayıs', 'haziran', 'temmuz', 'ağustos',
    'eylül', 'ekim', 'kasım', 'aralık', 'pazartesi', 'salı', 'çarşamba',
    'perşembe', 'cuma', 'cumartesi', 'pazar', 'windows', 'playstation', 'xbox',
    'nintendo', 'switch', 'linux', 'macos', 'android', 'ios', 'pc', 'tv', 'vr',
    'hd', '3d', '2d', 'ai', 'os', 'uk', 'us', 'eu', 'jp', 'tr', 'dr', 'mr',
    'ms', 'st', 'ki', 'ne', 'mi', 'mı', 'mu', 'mü', 'bi', 'el', 'ev', 'su',
    'at', 'ay', 'az', 'et', 'il', 'iz', 'ok', 'ol', 'ot', 'oy', 'öz', 'un',
    'in', 'to', 'of', 'by', 'or', 'as', 'is', 'it', 'be', 'do', 'go', 'he',
    'me', 'my', 'no', 'so', 'up', 'we', 'an', 'if', 'the', 'and', 'for', 'are',
    'but', 'not', 'you', 'all', 'can', 'was', 'one', 'our', 'out', 'his',
    'has', 'had', 'its', 'who', 'now', 'old', 'see', 'two', 'way', 'day',
  };

  static final _kelimeDeseni = RegExp(
    r"(?:[\p{Lu}]\.){2,}[\p{Lu}]?|[\p{Lu}]\.(?=\s+[\p{Lu}])|[\p{L}\p{N}][\p{L}\p{N}\-]*(?:'[\p{L}]+)?|[^\s\p{L}\p{N}]+",
    unicode: true,
  );
  static final _buyukHarfDeseni = RegExp(r'^[\p{Lu}]', unicode: true);
  static final _icBuyukHarfDeseni = RegExp(
    r'^[\p{L}]+[\p{Lu}][\p{L}\p{N}\-]*$',
    unicode: true,
  );
  static final _sayiDeseni = RegExp(r'^\d+$');
  static final _sonSayiDeseni = RegExp(
    r'\s+(?:\d+|I{1,3}|IV|VI{0,3}|IX|X)$',
    caseSensitive: false,
  );

  // Oyun adı ve hikâye metninden otomatik gizlenecek kelime/ifadeleri çıkarır.
  static List<String> otomatikKelimeler({
    required String ad,
    required String metin,
  }) {
    final sonuc = <String>{};

    void ekle(String aday, {bool kisaOzelIsim = false}) {
      final temiz = aday.trim();
      final minUzunluk = kisaOzelIsim ? 2 : 3;
      if (temiz.length < minUzunluk) return;
      final n = _norm(temiz);
      if (_atlananKelimeler.contains(n)) return;
      if (_sayiDeseni.hasMatch(temiz)) return;
      sonuc.add(temiz);
    }

    // 1. Oyun adından türetilen varyantlar
    final tamAd = ad.trim();
    if (tamAd.isNotEmpty) {
      ekle(tamAd);
      final parantezsiz = tamAd.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
      ekle(parantezsiz);

      final ikiNokta = parantezsiz.indexOf(':');
      final anaAd =
          ikiNokta > 0 ? parantezsiz.substring(0, ikiNokta).trim() : parantezsiz;
      ekle(anaAd);

      if (ikiNokta > 0) {
        final altBaslik = parantezsiz.substring(ikiNokta + 1).trim();
        ekle(altBaslik);
      }

      final numarasiz = anaAd.replaceAll(_sonSayiDeseni, '').trim();
      ekle(numarasiz);

      for (final aday in [parantezsiz, anaAd, numarasiz]) {
        if (aday.toLowerCase().startsWith('the ')) {
          ekle(aday.substring(4).trim());
        }
      }
    }

    if (metin.trim().isEmpty) return sonuc.toList();

    // 2. Hikâye metninden özel isimler ve oyun terimleri
    final eslesmeler = _kelimeDeseni.allMatches(metin).toList();
    var cumleBasi = true;
    var i = 0;

    while (i < eslesmeler.length) {
      final ham = eslesmeler[i].group(0)!;

      if (!RegExp(r'^[\p{L}\p{N}]', unicode: true).hasMatch(ham)) {
        if (RegExp(r'[.!?\n:]').hasMatch(ham)) {
          cumleBasi = true;
        }
        i++;
        continue;
      }

      final kok = _kokAl(ham);
      final buyuk = _buyukHarfDeseni.hasMatch(kok);
      final icBuyuk = _icBuyukHarfDeseni.hasMatch(kok);

      // Cümle başı kelime durak kelimesiyse (örn. "Kuzeni Roman", "İmparator Emhyr"),
      // sonraki özel ismi yutmadan normal akışa geç.
      if (cumleBasi && _atlananKelimeler.contains(_norm(kok))) {
        cumleBasi = false;
        i++;
        continue;
      }

      // Cümle ortası büyük harfli veya CamelCase (örn. GLaDOS) ifadeler
      if (icBuyuk || (buyuk && !cumleBasi)) {
        final parcalar = <String>[kok];
        var j = i + 1;
        while (j < eslesmeler.length) {
          final sonrakiHam = eslesmeler[j].group(0)!;
          if (!RegExp(r'^[\p{L}\p{N}]', unicode: true).hasMatch(sonrakiHam)) {
            break;
          }
          final sonrakiKok = _kokAl(sonrakiHam);
          if (_buyukHarfDeseni.hasMatch(sonrakiKok) ||
              _sayiDeseni.hasMatch(sonrakiKok)) {
            parcalar.add(sonrakiKok);
            j++;
          } else {
            break;
          }
        }

        final uygun =
            parcalar.where((p) => !_atlananKelimeler.contains(_norm(p))).toList();
        final numaraliYer =
            parcalar.length >= 2 && _sayiDeseni.hasMatch(parcalar.last);
        if (uygun.length >= 2 || numaraliYer) {
          ekle(parcalar.join(' '));
          for (final p in uygun) {
            if (p.length >= 2) ekle(p, kisaOzelIsim: true);
          }
        } else if (uygun.length == 1) {
          ekle(uygun.first, kisaOzelIsim: true);
        }

        cumleBasi = false;
        i = j;
        continue;
      }

      // Cümle başında ardışık 2+ büyük harfli kelime (örn. "James Sunderland", "Aperture Science")
      if (buyuk && cumleBasi) {
        final parcalar = <String>[kok];
        var j = i + 1;
        while (j < eslesmeler.length) {
          final sonrakiHam = eslesmeler[j].group(0)!;
          if (!RegExp(r'^[\p{L}\p{N}]', unicode: true).hasMatch(sonrakiHam)) {
            break;
          }
          final sonrakiKok = _kokAl(sonrakiHam);
          if (_buyukHarfDeseni.hasMatch(sonrakiKok)) {
            parcalar.add(sonrakiKok);
            j++;
          } else {
            break;
          }
        }

        if (parcalar.length >= 2) {
          final uygun =
              parcalar.where((p) => !_atlananKelimeler.contains(_norm(p))).toList();
          if (uygun.length >= 2) {
            ekle(parcalar.join(' '));
            for (final p in uygun) {
              if (p.length >= 2) ekle(p, kisaOzelIsim: true);
            }
          }
        }

        cumleBasi = false;
        i = j;
        continue;
      }

      cumleBasi = false;
      i++;
    }

    return sonuc.toList();
  }

  static String _kokAl(String kelime) {
    final idx = kelime.indexOf("'");
    return idx > 0 ? kelime.substring(0, idx) : kelime;
  }
}
