import '../services/sansur_servisi.dart';

class Oyun {
  final String id;
  final String ad;
  final String tur;
  final int yil;
  final String ozet;
  final String ozetEn;
  final String kapakUrl;
  final List<String> gizle;

  Oyun({
    required this.id,
    required this.ad,
    required this.tur,
    required this.yil,
    this.ozet = '',
    this.ozetEn = '',
    this.kapakUrl = '',
    this.gizle = const [],
  });

  Oyun copyWith({
    String? id,
    String? ad,
    String? tur,
    int? yil,
    String? ozet,
    String? ozetEn,
    String? kapakUrl,
    List<String>? gizle,
  }) => Oyun(
    id: id ?? this.id,
    ad: ad ?? this.ad,
    tur: tur ?? this.tur,
    yil: yil ?? this.yil,
    ozet: ozet ?? this.ozet,
    ozetEn: ozetEn ?? this.ozetEn,
    kapakUrl: kapakUrl ?? this.kapakUrl,
    gizle: gizle ?? this.gizle,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'ad': ad,
    'tur': tur,
    'yil': yil,
    'ozet': ozet,
    'ozetEn': ozetEn,
    'kapakUrl': kapakUrl,
    'gizle': gizle,
  };

  factory Oyun.fromJson(Map<String, dynamic> j) => Oyun(
    id: j['id'],
    ad: j['ad'],
    tur: j['tur'],
    yil: j['yil'],
    ozet: j['ozet'] ?? '',
    ozetEn: j['ozetEn'] ?? '',
    kapakUrl: j['kapakUrl'] ?? '',
    gizle: List<String>.from(j['gizle'] ?? []),
  );

  // Metindeki otomatik + manuel gizlenecek kelimeleri [?] ile değiştirir.
  // Yalnızca tam kelime olarak eşleşir: "Kane" gizlenince "Karakter" bozulmaz.
  String gizliMetin(String metin) {
    var sonuc = metin;
    final birlesik = <String>{
      ...SansurServisi.otomatikKelimeler(ad: ad, metin: metin),
      ...gizle.map((k) => k.trim()).where((k) => k.isNotEmpty),
    };
    final kelimeler = birlesik.toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    for (final k in kelimeler) {
      final kaynak = RegExp.escape(k);
      final desen = RegExp(
        '(?<![\\p{L}\\p{N}])$kaynak(?![\\p{L}\\p{N}])',
        unicode: true,
        caseSensitive: k.length <= 2,
      );
      sonuc = sonuc.replaceAll(desen, '[?]');
    }
    return sonuc;
  }

  String get gizliOzet => gizliMetin(ozet);
}
