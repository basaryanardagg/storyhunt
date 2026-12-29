import 'package:flutter/material.dart';

import '../models/oyun.dart';
import '../services/depo.dart';
import '../services/gunluk_oyun_servisi.dart';
import '../services/wiki_servisi.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';
import 'oyun_duzenle.dart';

class OyunYonetimi extends StatefulWidget {
  final Depo depo;
  const OyunYonetimi({super.key, required this.depo});

  @override
  State<OyunYonetimi> createState() => _OyunYonetimiState();
}

class _OyunYonetimiState extends State<OyunYonetimi> {
  final _ekleFormKey = GlobalKey<FormState>();
  final _ad = TextEditingController();
  final _tur = TextEditingController();
  final _yil = TextEditingController();
  final _gizle = TextEditingController();
  final _topluMetin = TextEditingController();
  bool _yukleniyor = false;
  bool _topluYukleniyor = false;
  bool _gunlukSekmesi = false;
  String _topluIlerleme = '';
  List<Oyun> _normalOyunlar = [];
  List<Oyun> _gunlukOyunlar = [];
  bool _listeYukleniyor = true;

  List<Oyun> get _oyunlar =>
      _gunlukSekmesi ? _gunlukOyunlar : _normalOyunlar;

  Set<String> get _tumKayitliAdlar => {
        ..._normalOyunlar.map((o) => o.ad.trim().toLowerCase()),
        ..._gunlukOyunlar.map((o) => o.ad.trim().toLowerCase()),
      };

  @override
  void initState() {
    super.initState();
    _listeyiYenile();
  }

  @override
  void dispose() {
    _ad.dispose();
    _tur.dispose();
    _yil.dispose();
    _gizle.dispose();
    _topluMetin.dispose();
    super.dispose();
  }

  Future<void> _listeyiYenile() async {
    final sonuclar = await Future.wait([
      widget.depo.oyunlar(),
      widget.depo.gunlukOyunlar(),
    ]);
    if (!mounted) return;
    setState(() {
      _normalOyunlar = sonuclar[0];
      _gunlukOyunlar = sonuclar[1];
      _listeYukleniyor = false;
    });
  }

  List<String> _gizleListesi() => _gizle.text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Future<void> _ekle() async {
    if (!_ekleFormKey.currentState!.validate()) return;

    final ad = _ad.text.trim();
    final yil = int.parse(_yil.text.trim());

    if (_tumKayitliAdlar.contains(ad.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Bu oyun zaten Normal veya Günlük listede kayıtlı (çakışma engellendi)',
              'This game already exists in Normal or Daily list',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _yukleniyor = true);
    final bilgi = await WikiServisi.bilgiGetir(ad, yil: yil);
    if (!mounted) return;

    if (bilgi == null) {
      setState(() => _yukleniyor = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Vikipedi\'de bu adla madde bulunamadı ya da internet yok',
              'No page with this title was found on Wikipedia, or there is no internet connection',
            ),
          ),
        ),
      );
      return;
    }

    final enBilgi = await WikiServisi.bilgiGetir(ad, yil: yil, dil: 'en');
    if (!mounted) return;
    setState(() => _yukleniyor = false);

    final yeniOyun = Oyun(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      ad: ad,
      tur: _tur.text.trim(),
      yil: yil,
      ozet: bilgi.ozet,
      ozetEn: enBilgi?.ozet ?? '',
      kapakUrl: bilgi.kapakUrl ?? '',
      gizle: _gizleListesi(),
    );

    if (_gunlukSekmesi) {
      await widget.depo.gunlukOyunKaydet(yeniOyun);
    } else {
      await widget.depo.oyunKaydet(yeniOyun);
    }

    for (final c in [_ad, _tur, _yil, _gizle]) {
      c.clear();
    }
    await _listeyiYenile();
  }

  Future<void> _topluEkle() async {
    if (_topluYukleniyor) return;

    final satirlar = _topluMetin.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (satirlar.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'İçe aktarılacak oyun satırı yok',
              'There are no game rows to import',
            ),
          ),
        ),
      );
      return;
    }

    setState(() {
      _topluYukleniyor = true;
      _topluIlerleme = AppSettings.t(
        '0 / ${satirlar.length} işleniyor',
        'Processing 0 / ${satirlar.length}',
      );
    });

    final mevcutlar = await Future.wait([
      widget.depo.oyunlar(),
      widget.depo.gunlukOyunlar(),
    ]);
    if (!mounted) return;
    final mevcutAdlar = {
      ...mevcutlar[0].map((o) => o.ad.trim().toLowerCase()),
      ...mevcutlar[1].map((o) => o.ad.trim().toLowerCase()),
    };

    var eklenen = 0;
    var atlanan = 0;
    final basarisiz = <MapEntry<String, String>>[];

    for (var index = 0; index < satirlar.length; index++) {
      final satir = satirlar[index];
      final parcalar = satir.split('|').map((p) => p.trim()).toList();

      if (parcalar.length != 3 || parcalar[0].isEmpty || parcalar[2].isEmpty) {
        basarisiz.add(
          MapEntry(
            satir,
            AppSettings.t('ayrıştırılamadı', 'could not be parsed'),
          ),
        );
        setState(() {
          _topluIlerleme = AppSettings.t(
            '${index + 1} / ${satirlar.length} işleniyor',
            'Processing ${index + 1} / ${satirlar.length}',
          );
        });
        continue;
      }

      final ad = parcalar[0];
      final yil = int.tryParse(parcalar[1]);
      final tur = parcalar[2];
      if (yil == null) {
        basarisiz.add(
          MapEntry(
            satir,
            AppSettings.t('ayrıştırılamadı', 'could not be parsed'),
          ),
        );
        setState(() {
          _topluIlerleme = AppSettings.t(
            '${index + 1} / ${satirlar.length} işleniyor',
            'Processing ${index + 1} / ${satirlar.length}',
          );
        });
        continue;
      }

      if (mevcutAdlar.contains(ad.toLowerCase())) {
        atlanan++;
        setState(() {
          _topluIlerleme = AppSettings.t(
            '${index + 1} / ${satirlar.length} işleniyor',
            'Processing ${index + 1} / ${satirlar.length}',
          );
        });
        continue;
      }

      final bilgi = await WikiServisi.bilgiGetir(ad, yil: yil);
      if (!mounted) return;
      var bilgiForRetry = bilgi;
      if (bilgiForRetry == null) {
        await Future.delayed(const Duration(seconds: 5));
        if (!mounted) return;
        bilgiForRetry = await WikiServisi.bilgiGetir(ad, yil: yil);
        if (!mounted) return;
      }
      final enBilgi = await WikiServisi.bilgiGetir(ad, yil: yil, dil: 'en');
      if (!mounted) return;

      if (bilgiForRetry == null) {
        basarisiz.add(
          MapEntry(
            satir,
            AppSettings.t('Vikipedi\'de bulunamadı', 'Not found on Wikipedia'),
          ),
        );
      } else {
        final yeniOyun = Oyun(
          id: '${DateTime.now().microsecondsSinceEpoch}_$index',
          ad: ad,
          tur: tur,
          yil: yil,
          ozet: bilgiForRetry.ozet,
          kapakUrl: bilgiForRetry.kapakUrl ?? '',
          ozetEn: enBilgi?.ozet ?? '',
          gizle: const [],
        );
        if (_gunlukSekmesi) {
          await widget.depo.gunlukOyunKaydet(yeniOyun);
        } else {
          await widget.depo.oyunKaydet(yeniOyun);
        }
        if (!mounted) return;
        mevcutAdlar.add(ad.toLowerCase());
        eklenen++;
      }

      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      setState(() {
        _topluIlerleme = AppSettings.t(
          '${index + 1} / ${satirlar.length} işleniyor',
          'Processing ${index + 1} / ${satirlar.length}',
        );
      });
    }

    if (!mounted) return;
    setState(() {
      _topluYukleniyor = false;
      _topluIlerleme = '';
    });
    await _listeyiYenile();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppSettings.t('Toplu ekleme sonucu', 'Bulk add results')),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppSettings.t('Eklenen: $eklenen', 'Added: $eklenen')),
                Text(AppSettings.t('Atlanan: $atlanan', 'Skipped: $atlanan')),
                const SizedBox(height: 8),
                Text(
                  AppSettings.t(
                    'Başarısız: ${basarisiz.length}',
                    'Failed: ${basarisiz.length}',
                  ),
                ),
                for (final hata in basarisiz) ...[
                  const SizedBox(height: 6),
                  Text('${hata.key} - ${hata.value}'),
                ],
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppSettings.t('Tamam', 'Done')),
          ),
        ],
      ),
    );
    if (!mounted) return;
  }

  Future<void> _duzenle(Oyun o) async {
    final degisti = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OyunDuzenle(
          depo: widget.depo,
          oyun: o,
          gunlukMu: _gunlukSekmesi,
        ),
      ),
    );
    if (degisti == true) await _listeyiYenile();
  }

  Future<void> _sil(Oyun o) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppSettings.t('Oyunu sil', 'Delete game')),
        content: Text(
          _gunlukSekmesi
              ? AppSettings.t(
                  '"${o.ad}" günlük oyun havuzundan silinsin mi?',
                  'Delete "${o.ad}" from the daily game pool?',
                )
              : AppSettings.t(
                  '"${o.ad}" silinsin mi? Kullanıcıların bu oyundaki ilerlemesi de temizlenir.',
                  'Delete "${o.ad}"? Players\' progress for this game will also be cleared.',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppSettings.t('Vazgeç', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppSettings.t('Sil', 'Delete')),
          ),
        ],
      ),
    );
    if (onay != true) return;
    if (_gunlukSekmesi) {
      await widget.depo.gunlukOyunSil(o.id);
    } else {
      await widget.depo.oyunSil(o.id);
    }
    await _listeyiYenile();
  }

  @override
  Widget build(BuildContext context) {
    final bugununGunlukId = _gunlukSekmesi
        ? GunlukOyunServisi.gununOyunuSec(_gunlukOyunlar, DateTime.now())?.id
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppSettings.t('Oyun Yönetimi', 'Game Management')),
      ),
      body: _listeYukleniyor
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    GradientHeader(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppSettings.t('Oyun Yönetimi', 'Game Management'),
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(color: AppTheme.headerForeground),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment<bool>(
                          value: false,
                          icon: const Icon(Icons.layers_rounded),
                          label: Text(
                            AppSettings.t(
                              'Normal (${_normalOyunlar.length})',
                              'Normal (${_normalOyunlar.length})',
                            ),
                          ),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          icon: const Icon(Icons.auto_awesome_rounded),
                          label: Text(
                            AppSettings.t(
                              'Günlük (${_gunlukOyunlar.length})',
                              'Daily (${_gunlukOyunlar.length})',
                            ),
                          ),
                        ),
                      ],
                      selected: {_gunlukSekmesi},
                      onSelectionChanged: (selection) {
                        setState(() => _gunlukSekmesi = selection.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _gunlukSekmesi
                          ? AppSettings.t(
                              'Günlük havuza oyun ekle (00:00\'da otomatik sırayla seçilir)',
                              'Add to Daily pool (auto-rotates at 00:00)',
                            )
                          : AppSettings.t('Yeni oyun ekle', 'Add a new game'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      child: Form(
                        key: _ekleFormKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _ad,
                              maxLength: 50,
                              validator: (value) =>
                                  value?.trim().isNotEmpty == true
                                  ? null
                                  : AppSettings.t(
                                      'Oyun adı gerekli',
                                      'Game name is required',
                                    ),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(
                                  Icons.sports_esports_outlined,
                                ),
                                labelText: AppSettings.t(
                                  'Oyun adı',
                                  'Game name',
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _tur,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.category_outlined),
                                labelText: AppSettings.t('Tür', 'Genre'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _yil,
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                final yilMetni = value?.trim() ?? '';
                                if (yilMetni.isEmpty) {
                                  return AppSettings.t(
                                    'Çıkış yılı gerekli',
                                    'Release year is required',
                                  );
                                }
                                final yil = int.tryParse(yilMetni);
                                if (yil == null || yil < 1950 || yil > 2030) {
                                  return AppSettings.t(
                                    'Geçerli bir yıl girin (1950-2030)',
                                    'Enter a valid year (1950-2030)',
                                  );
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                prefixIcon: const Icon(
                                  Icons.calendar_today_outlined,
                                ),
                                labelText: AppSettings.t(
                                  'Çıkış yılı',
                                  'Release year',
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _gizle,
                              decoration: InputDecoration(
                                prefixIcon: const Icon(
                                  Icons.visibility_off_outlined,
                                ),
                                labelText: AppSettings.t(
                                  'Ek gizlenecek kelimeler (isteğe bağlı, virgülle)',
                                  'Additional words to hide (optional, comma-separated)',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _yukleniyor ? null : _ekle,
                      child: _yukleniyor
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(AppSettings.t('Oyun Ekle', 'Add Game')),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppSettings.t('Toplu oyun ekle', 'Bulk add games'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      child: TextField(
                        controller: _topluMetin,
                        enabled: !_topluYukleniyor,
                        minLines: 5,
                        maxLines: 10,
                        keyboardType: TextInputType.multiline,
                        decoration: InputDecoration(
                          labelText: AppSettings.t(
                            'Toplu ekle (Ad | Yıl | Tür, her satır bir oyun)',
                            'Bulk add (Name | Year | Genre, one game per line)',
                          ),
                          alignLabelWithHint: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _topluYukleniyor ? null : _topluEkle,
                      child: _topluYukleniyor
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(AppSettings.t('Toplu ekle', 'Bulk add')),
                    ),
                    if (_topluIlerleme.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(_topluIlerleme, textAlign: TextAlign.center),
                    ],
                    const Divider(height: 32),
                    Text(
                      AppSettings.t(
                        'Kayıtlı oyunlar: ${_oyunlar.length}',
                        'Saved games: ${_oyunlar.length}',
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (_oyunlar.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          AppSettings.t(
                            'Henüz kayıtlı oyun yok.',
                            'No saved games yet.',
                          ),
                        ),
                      ),
                    for (final o in _oyunlar) ...[
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.goldRich.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                            ),
                            child: Text(
                              o.ad.isEmpty
                                  ? '?'
                                  : o.ad.substring(0, 1).toUpperCase(),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                                  ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(child: Text('${o.ad} (${o.yil})')),
                              if (bugununGunlukId == o.id)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.gold.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppTheme.goldRich,
                                    ),
                                  ),
                                  child: Text(
                                    AppSettings.t('Bugün', 'Today'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppTheme.goldRich,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            '${o.tur.isEmpty ? AppSettings.t("Tür yok", "No genre") : o.tur} · ${o.ozet.isEmpty ? AppSettings.t("özet yok", "no summary") : AppSettings.t("özet var", "summary available")}',
                          ),
                          onTap: () => _duzenle(o),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            tooltip: AppSettings.t('Sil', 'Delete'),
                            onPressed: () => _sil(o),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}
