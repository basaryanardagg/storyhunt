class Kullanici {
  final String uid;
  final String kullaniciAdi;
  final String arkadasKodu;
  final String fotoUrl;
  final bool admin;
  final int puan;
  final int coin;
  final String sonCoinTarihi;
  final String sonGunlukTarihi;
  final int gunlukSeri;
  final List<String> cozulenOyunlar;
  final Map<String, int> gunlukAktiflik;
  final List<String> arkadaslar;
  final List<String> gelenIstekler;
  final List<String> gidenIstekler;
  final List<String> reddedilenIstekler;

  const Kullanici({
    required this.uid,
    required this.kullaniciAdi,
    this.arkadasKodu = '',
    this.fotoUrl = '',
    this.admin = false,
    this.puan = 0,
    this.coin = 50,
    this.sonCoinTarihi = '',
    this.sonGunlukTarihi = '',
    this.gunlukSeri = 0,
    this.cozulenOyunlar = const [],
    this.gunlukAktiflik = const {},
    this.arkadaslar = const [],
    this.gelenIstekler = const [],
    this.gidenIstekler = const [],
    this.reddedilenIstekler = const [],
  });

  static String varsayilanKod(String uid) {
    const alfabe = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    var hash = 0;
    for (final code in uid.codeUnits) {
      hash = ((hash * 31) + code) & 0x7FFFFFFF;
    }
    final buf = StringBuffer('SH-');
    for (var i = 0; i < 6; i++) {
      buf.write(alfabe[(hash + i * 7) % alfabe.length]);
      hash = ((hash * 1103515245) + 12345) & 0x7FFFFFFF;
    }
    return buf.toString();
  }

  factory Kullanici.fromMap(String uid, Map<String, dynamic> m) {
    final hamAktiflik = m['gunlukAktiflik'];
    final aktiflik = <String, int>{};
    if (hamAktiflik is Map) {
      hamAktiflik.forEach((k, v) {
        if (k is String && v is num) {
          aktiflik[k] = v.toInt();
        }
      });
    }
    final kod = (m['arkadasKodu'] as String? ?? '').trim();
    return Kullanici(
      uid: uid,
      kullaniciAdi: m['kullaniciAdi'] as String? ?? '',
      arkadasKodu: kod.isEmpty ? varsayilanKod(uid) : kod,
      fotoUrl: (m['fotoUrl'] as String? ?? '').trim(),
      admin: m['admin'] as bool? ?? false,
      puan: (m['puan'] as num?)?.toInt() ?? 0,
      coin: (m['coin'] as num?)?.toInt() ?? 50,
      sonCoinTarihi: (m['sonCoinTarihi'] as String? ?? '').trim(),
      sonGunlukTarihi: (m['sonGunlukTarihi'] as String? ?? '').trim(),
      gunlukSeri: (m['gunlukSeri'] as num?)?.toInt() ?? 0,
      cozulenOyunlar: List<String>.from(m['cozulenOyunlar'] ?? const []),
      gunlukAktiflik: aktiflik,
      arkadaslar: List<String>.from(m['arkadaslar'] ?? const []),
      gelenIstekler: List<String>.from(m['gelenIstekler'] ?? const []),
      gidenIstekler: List<String>.from(m['gidenIstekler'] ?? const []),
      reddedilenIstekler: List<String>.from(
        m['reddedilenIstekler'] ?? const [],
      ),
    );
  }

  Map<String, dynamic> toMap() => {
        'kullaniciAdi': kullaniciAdi,
        'arkadasKodu': arkadasKodu.isEmpty ? varsayilanKod(uid) : arkadasKodu,
        'fotoUrl': fotoUrl,
        'admin': admin,
        'puan': puan,
        'coin': coin,
        'sonCoinTarihi': sonCoinTarihi,
        'sonGunlukTarihi': sonGunlukTarihi,
        'gunlukSeri': gunlukSeri,
        'cozulenOyunlar': cozulenOyunlar,
        'gunlukAktiflik': gunlukAktiflik,
        'arkadaslar': arkadaslar,
        'gelenIstekler': gelenIstekler,
        'gidenIstekler': gidenIstekler,
        'reddedilenIstekler': reddedilenIstekler,
      };

  Kullanici copyWith({
    String? kullaniciAdi,
    String? arkadasKodu,
    String? fotoUrl,
    bool? admin,
    int? puan,
    int? coin,
    String? sonCoinTarihi,
    String? sonGunlukTarihi,
    int? gunlukSeri,
    List<String>? cozulenOyunlar,
    Map<String, int>? gunlukAktiflik,
    List<String>? arkadaslar,
    List<String>? gelenIstekler,
    List<String>? gidenIstekler,
    List<String>? reddedilenIstekler,
  }) => Kullanici(
        uid: uid,
        kullaniciAdi: kullaniciAdi ?? this.kullaniciAdi,
        arkadasKodu: arkadasKodu ?? this.arkadasKodu,
        fotoUrl: fotoUrl ?? this.fotoUrl,
        admin: admin ?? this.admin,
        puan: puan ?? this.puan,
        coin: coin ?? this.coin,
        sonCoinTarihi: sonCoinTarihi ?? this.sonCoinTarihi,
        sonGunlukTarihi: sonGunlukTarihi ?? this.sonGunlukTarihi,
        gunlukSeri: gunlukSeri ?? this.gunlukSeri,
        cozulenOyunlar: cozulenOyunlar ?? this.cozulenOyunlar,
        gunlukAktiflik: gunlukAktiflik ?? this.gunlukAktiflik,
        arkadaslar: arkadaslar ?? this.arkadaslar,
        gelenIstekler: gelenIstekler ?? this.gelenIstekler,
        gidenIstekler: gidenIstekler ?? this.gidenIstekler,
        reddedilenIstekler: reddedilenIstekler ?? this.reddedilenIstekler,
      );
}
