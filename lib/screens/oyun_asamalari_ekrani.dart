import 'dart:async';

import 'package:flutter/material.dart';

import '../models/kullanici.dart';
import '../models/oyun.dart';
import '../services/depo.dart';
import '../services/gunluk_oyun_servisi.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_cuzdan_sheet.dart';
import '../widgets/ui_parts.dart';
import 'oyna_ekrani.dart';

class OyunAsamalariEkrani extends StatefulWidget {
  final Depo depo;
  final Kullanici kullanici;
  final DateTime Function()? saatSaglayici;

  const OyunAsamalariEkrani({
    super.key,
    required this.depo,
    required this.kullanici,
    this.saatSaglayici,
  });

  @override
  State<OyunAsamalariEkrani> createState() => _OyunAsamalariEkraniState();
}

class _OyunAsamalariEkraniState extends State<OyunAsamalariEkrani> {
  late Kullanici _kullanici;
  List<Oyun> _oyunlar = [];
  Oyun? _gunlukOyun;
  bool _yukleniyor = true;
  String? _hata;
  Timer? _sayacTimer;
  Duration _kalanSure = Duration.zero;

  @override
  void initState() {
    super.initState();
    _kullanici = widget.kullanici;
    _verileriYukle();
  }

  @override
  void dispose() {
    _sayacTimer?.cancel();
    super.dispose();
  }

  DateTime _simdi() => (widget.saatSaglayici ?? DateTime.now)();

  int get _aktifIndex {
    for (var i = 0; i < _oyunlar.length; i++) {
      if (!_kullanici.cozulenOyunlar.contains(_oyunlar[i].id)) {
        return i;
      }
    }
    return -1;
  }

  bool get _tumOyunlarBitti => _oyunlar.isNotEmpty && _aktifIndex == -1;

  bool get _bugunGunlukTamamlandi =>
      _kullanici.sonGunlukTarihi == GunlukOyunServisi.tarihAnahtari(_simdi());

  Duration _yarinaKalanSure() {
    final now = _simdi();
    final yarinGeceYarisi = DateTime(now.year, now.month, now.day + 1);
    final fark = yarinGeceYarisi.difference(now);
    return fark.isNegative ? Duration.zero : fark;
  }

  String _sureMetni(Duration d) {
    final toplamSaniye = d.inSeconds < 0 ? 0 : d.inSeconds;
    final saat = (toplamSaniye ~/ 3600).toString().padLeft(2, '0');
    final dakika = ((toplamSaniye % 3600) ~/ 60).toString().padLeft(2, '0');
    final saniye = (toplamSaniye % 60).toString().padLeft(2, '0');
    return '$saat:$dakika:$saniye';
  }

  Future<void> _verileriYukle() async {
    setState(() {
      _yukleniyor = _oyunlar.isEmpty;
      _hata = null;
    });
    try {
      final sonuclar = await Future.wait([
        widget.depo.oyunlar(),
        widget.depo.kullaniciGetir(_kullanici.uid),
      ]);
      if (!mounted) return;
      final tumOyunlar = sonuclar[0] as List<Oyun>;
      final guncel = sonuclar[1] as Kullanici?;
      final hazirOyunlar = tumOyunlar.where((o) => o.ozet.isNotEmpty).toList();
      final haricAdlar = hazirOyunlar.map((o) => o.ad).toSet();
      final gunluk = await GunlukOyunServisi.gununOyununuYukle(
        _simdi(),
        haricAdlar: haricAdlar,
      );
      if (!mounted) return;
      setState(() {
        _oyunlar = hazirOyunlar;
        _gunlukOyun = gunluk;
        if (guncel != null) _kullanici = guncel;
        _yukleniyor = false;
      });
      _sayaciGuncelle();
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
          'Oyun aşamaları yüklenemedi. İnternet bağlantınızı kontrol edin.',
          'Failed to load stages. Please check your internet connection.',
        );
        _yukleniyor = false;
      });
    }
  }

  void _sayaciGuncelle() {
    _sayacTimer?.cancel();
    _sayacTimer = null;
    if (_tumOyunlarBitti || _bugunGunlukTamamlandi) {
      _kalanSure = _yarinaKalanSure();
      _sayacTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _kalanSure = _yarinaKalanSure();
        });
      });
    }
  }

  Future<void> _gunlukAsamayiAc(Oyun oyun) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OynaEkrani(
          depo: widget.depo,
          kullanici: _kullanici,
          baslangicOyunu: oyun,
          gunlukMod: true,
        ),
      ),
    );
    if (!mounted) return;
    await _verileriYukle();
  }

  Widget _gunlukAsamaKarti(int sira, Oyun oyun) {
    final cozuldu = _bugunGunlukTamamlandi;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (cozuldu) {
      return AppCard(
        onTap: () => _gunlukAsamayiAc(oyun),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.goldRich.withValues(alpha: 0.6),
                ),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppTheme.goldRich,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$sira. ${oyun.ad}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppSettings.t(
                      'Günün Oyunu ✓ • Yeni oyun: ${_sureMetni(_kalanSure)}',
                      'Daily Game ✓ • Next in: ${_sureMetni(_kalanSure)}',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.check_circle_rounded,
              color: colorScheme.tertiary,
            ),
          ],
        ),
      );
    }

    return Material(
      color: isDark ? AppTheme.indigoMid : AppTheme.midnight,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: () => _gunlukAsamayiAc(oyun),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: 0.85),
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gold.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppTheme.gold,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$sira. ${AppSettings.t('Günün Oyunu', 'Daily Challenge')}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.headerForeground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppSettings.t(
                        'Özel günlük aşama • +12 Puan',
                        'Special daily stage • +12 Pts',
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.gold,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: AppTheme.gold,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _asamayiAc(Oyun oyun) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OynaEkrani(
          depo: widget.depo,
          kullanici: _kullanici,
          baslangicOyunu: oyun,
          oncedenYuklenenOyunlar: _oyunlar,
        ),
      ),
    );
    if (!mounted) return;
    await _verileriYukle();
  }

  Widget _asamaButonu(int index, Oyun oyun, int aktifIndex) {
    final cozuldu = _kullanici.cozulenOyunlar.contains(oyun.id);
    final aktif = index == aktifIndex;
    final sira = index + 1;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (cozuldu) {
      return AppCard(
        onTap: () => _asamayiAc(oyun),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colorScheme.tertiary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colorScheme.tertiary.withValues(alpha: 0.4),
                ),
              ),
              child: Icon(
                Icons.check_circle_rounded,
                color: colorScheme.tertiary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                '$sira. ${oyun.ad}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      );
    }

    if (aktif) {
      final accent = isDark ? AppTheme.midnight : AppTheme.gold;
      return Material(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () => _asamayiAc(oyun),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 78,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? AppTheme.gold
                    : AppTheme.gold.withValues(alpha: 0.7),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? AppTheme.gold : AppTheme.indigoDeep)
                      .withValues(alpha: 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: accent,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    '$sira. ${AppSettings.t('Oyun', 'Game')}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colorScheme.onPrimary,
                    ),
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, color: colorScheme.onPrimary),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.lock_outline_rounded,
              color: colorScheme.onSurfaceVariant,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              '$sira. ${AppSettings.t('Oyun', 'Game')}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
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
          title: Text(AppSettings.t('Oyun Aşamaları', 'Game Stages')),
          centerTitle: true,
        ),
        body: ErrorRetryView(message: _hata!, onRetry: _verileriYukle),
      );
    }

    final aktifIndex = _aktifIndex;
    final cozulenSayisi = _oyunlar
        .where((o) => _kullanici.cozulenOyunlar.contains(o.id))
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppSettings.t('Oyun Aşamaları', 'Game Stages')),
        centerTitle: true,
      ),
      body: _oyunlar.isEmpty
          ? Center(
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
            )
          : RefreshIndicator(
              onRefresh: _verileriYukle,
              child: Center(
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
                            AppSettings.t('Oyun Aşamaları', 'Game Stages'),
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: AppTheme.headerForeground),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: StatTile(
                              icon: Icons.emoji_events_rounded,
                              value: '${_kullanici.puan}',
                              label: AppSettings.t('Puan', 'Score'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => showCoinCuzdanSheet(
                                context: context,
                                depo: widget.depo,
                                kullanici: _kullanici,
                                onKullaniciDegisti: (guncel) {
                                  if (!mounted) return;
                                  setState(() => _kullanici = guncel);
                                },
                              ),
                              child: StatTile(
                                icon: Icons.monetization_on_rounded,
                                value: '${_kullanici.coin}',
                                label: AppSettings.t('Coin (+)', 'Coins (+)'),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppSettings.t(
                                'İlerleme: $cozulenSayisi / ${_oyunlar.length}',
                                'Progress: $cozulenSayisi / ${_oyunlar.length}',
                              ),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: cozulenSayisi / _oyunlar.length,
                                minHeight: 10,
                                color: AppTheme.goldRich,
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHighest,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_tumOyunlarBitti && aktifIndex >= 0) ...[
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => _asamayiAc(_oyunlar[aktifIndex]),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            AppSettings.t(
                              'Devam Et — ${aktifIndex + 1}. Oyun',
                              'Continue — Game ${aktifIndex + 1}',
                            ),
                          ),
                        ),
                      ],
                      if (_tumOyunlarBitti) ...[
                        const SizedBox(height: 12),
                        AppCard(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.timer_outlined,
                                size: 32,
                                color: AppTheme.amber,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppSettings.t(
                                        'Tüm oyunlar tamamlandı!',
                                        'All games completed!',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppSettings.t(
                                        'Yarın 00:00 sayacı: ${_sureMetni(_kalanSure)}',
                                        'Countdown to 00:00 tomorrow: ${_sureMetni(_kalanSure)}',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      for (var i = 0; i < _oyunlar.length; i++) ...[
                        _asamaButonu(i, _oyunlar[i], aktifIndex),
                        const SizedBox(height: 12),
                      ],
                      if (_gunlukOyun != null) ...[
                        _gunlukAsamaKarti(_oyunlar.length + 1, _gunlukOyun!),
                        const SizedBox(height: 12),
                      ],
                      if (_tumOyunlarBitti && _gunlukOyun == null)
                        OutlinedButton(
                          onPressed: null,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  AppSettings.t(
                                    '${_oyunlar.length + 1}. Yeni oyun bekleniyor (${_sureMetni(_kalanSure)})',
                                    '${_oyunlar.length + 1}. Waiting for a new game (${_sureMetni(_kalanSure)})',
                                  ),
                                ),
                              ),
                              const Icon(Icons.hourglass_bottom),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
