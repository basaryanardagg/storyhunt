class SkorPaylasim {
  SkorPaylasim._();

  static const _aylarTr = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
  static const _aylarEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Oyun adını ifşa etmeden (spoiler'sız) paylaşılabilir skor metni üretir.
  static String metinOlustur({
    required int yanlisSayisi,
    required int ipucuSayisi,
    required int seri,
    required bool ingilizce,
    bool gunlukMod = false,
    int? asamaNo,
    DateTime? tarih,
  }) {
    final g = tarih ?? DateTime.now();
    final ay = ingilizce ? _aylarEn[g.month - 1] : _aylarTr[g.month - 1];
    final tarihMetni = '${g.day} $ay';

    final baslik = gunlukMod
        ? (ingilizce
              ? 'StoryHunt 🌟 Daily Challenge ($tarihMetni)'
              : 'StoryHunt 🌟 Günün Oyunu ($tarihMetni)')
        : 'StoryHunt 🔎 ${asamaNo != null ? '#$asamaNo' : ''}';

    final gosterilenYanlis = yanlisSayisi.clamp(0, 6);
    final kutular = '${'❌' * gosterilenYanlis}🟩';
    final deneme = yanlisSayisi + 1;

    final sonucSatiri = yanlisSayisi == 0
        ? (ingilizce
              ? '$kutular First try!'
              : '$kutular Tekte bildim!')
        : (ingilizce
              ? '$kutular Solved in $deneme tries!'
              : '$kutular $deneme. denemede bildim!');

    final detaylar = <String>[
      ingilizce ? '💡 Hints: $ipucuSayisi' : '💡 İpucu: $ipucuSayisi',
    ];
    if (seri >= 1) {
      detaylar.add(
        gunlukMod
            ? (ingilizce ? '🔥 Daily Streak: $seri' : '🔥 Günlük Seri: $seri')
            : (ingilizce ? '🔥 Streak: $seri' : '🔥 Seri: $seri'),
      );
    }

    return '$baslik\n$sonucSatiri\n${detaylar.join(' | ')}';
  }
}
