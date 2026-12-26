import 'dart:async';
import 'package:flutter/material.dart';

import '../models/kullanici.dart';
import '../services/depo.dart';
import '../theme/app_theme.dart';

Future<void> showCoinCuzdanSheet({
  required BuildContext context,
  required Depo depo,
  required Kullanici kullanici,
  required ValueChanged<Kullanici> onKullaniciDegisti,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _CoinCuzdanIcerik(
      depo: depo,
      kullanici: kullanici,
      onKullaniciDegisti: onKullaniciDegisti,
    ),
  );
}

class _CoinCuzdanIcerik extends StatefulWidget {
  final Depo depo;
  final Kullanici kullanici;
  final ValueChanged<Kullanici> onKullaniciDegisti;

  const _CoinCuzdanIcerik({
    required this.depo,
    required this.kullanici,
    required this.onKullaniciDegisti,
  });

  @override
  State<_CoinCuzdanIcerik> createState() => _CoinCuzdanIcerikState();
}

class _CoinCuzdanIcerikState extends State<_CoinCuzdanIcerik> {
  late Kullanici _kullanici;
  bool _islemde = false;
  String? _bilgiMesaji;
  Timer? _sayacTimer;
  Duration _kalanSure = Duration.zero;

  @override
  void initState() {
    super.initState();
    _kullanici = widget.kullanici;
    _sayaciGuncelle();
  }

  @override
  void dispose() {
    _sayacTimer?.cancel();
    super.dispose();
  }

  String _bugunKey() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  bool get _bugunAlindi => _kullanici.sonCoinTarihi == _bugunKey();

  Duration _geceYarisinaKalan() {
    final now = DateTime.now();
    final yarin = DateTime(now.year, now.month, now.day + 1);
    final fark = yarin.difference(now);
    return fark.isNegative ? Duration.zero : fark;
  }

  String _sureMetni(Duration d) {
    final toplam = d.inSeconds < 0 ? 0 : d.inSeconds;
    final saat = (toplam ~/ 3600).toString().padLeft(2, '0');
    final dakika = ((toplam % 3600) ~/ 60).toString().padLeft(2, '0');
    final saniye = (toplam % 60).toString().padLeft(2, '0');
    return '$saat:$dakika:$saniye';
  }

  void _sayaciGuncelle() {
    _sayacTimer?.cancel();
    _sayacTimer = null;
    if (_bugunAlindi) {
      _kalanSure = _geceYarisinaKalan();
      _sayacTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _kalanSure = _geceYarisinaKalan();
        });
      });
    }
  }

  Future<void> _gunlukBonusAl() async {
    setState(() {
      _islemde = true;
      _bilgiMesaji = null;
    });
    try {
      final yeni = await widget.depo.gunlukCoinAl(_kullanici.uid, miktar: 30);
      if (!mounted) return;
      final guncel = _kullanici.copyWith(
        coin: yeni,
        sonCoinTarihi: _bugunKey(),
      );
      _kullanici = guncel;
      widget.onKullaniciDegisti(guncel);
      setState(() {
        _islemde = false;
        _bilgiMesaji = AppSettings.t(
          '+30 Günlük Coin eklendi! Bir sonraki hak 00:00\'dan sonra açılır.',
          '+30 Daily Coins added! Next claim unlocks after 00:00.',
        );
      });
      _sayaciGuncelle();
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      setState(() {
        _islemde = false;
        _bilgiMesaji = e.mesaj;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _islemde = false;
        _bilgiMesaji = AppSettings.t(
          'İşlem tamamlanamadı.',
          'Could not complete action.',
        );
      });
    }
  }

  Future<void> _demoCoinEkle() async {
    setState(() {
      _islemde = true;
      _bilgiMesaji = null;
    });
    try {
      final yeni = await widget.depo.coinDegistir(_kullanici.uid, 100);
      if (!mounted) return;
      final guncel = _kullanici.copyWith(coin: yeni);
      _kullanici = guncel;
      widget.onKullaniciDegisti(guncel);
      setState(() {
        _islemde = false;
        _bilgiMesaji = AppSettings.t(
          '+100 Demo Coin bakiyene eklendi!',
          '+100 Demo Coins added to your balance!',
        );
      });
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      setState(() {
        _islemde = false;
        _bilgiMesaji = e.mesaj;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final alindi = _bugunAlindi;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.gold, AppTheme.cyanGlow],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.midnight, AppTheme.indigoMid],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.gold.withValues(alpha: 0.7),
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.monetization_on_rounded,
                    color: AppTheme.gold,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppSettings.t('Coin Bakiyen', 'Your Coin Balance'),
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: AppTheme.gold),
                      ),
                      Text(
                        '${_kullanici.coin} Coin',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: AppTheme.headerForeground),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            AppSettings.t(
              'Her gün 00:00\'dan sonra günlük ücretsiz Coin alabilir veya mağazadan Coin yükleyebilirsin. 20 Coin ile puan kaybetmeden ipucu aç!',
              'Claim free daily Coins after 00:00 each day or top up from the store. Spend 20 Coins for a free hint without losing score!',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_bilgiMesaji != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _bilgiMesaji!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: (_islemde || alindi) ? null : _gunlukBonusAl,
            icon: Icon(
              alindi ? Icons.timer_outlined : Icons.card_giftcard_rounded,
            ),
            label: Text(
              alindi
                  ? AppSettings.t(
                      'Sonraki Günlük Coin (00:00): ${_sureMetni(_kalanSure)}',
                      'Next Daily Coin (00:00): ${_sureMetni(_kalanSure)}',
                    )
                  : AppSettings.t(
                      'Günlük Ücretsiz Coin Al (+30 Coin)',
                      'Claim Daily Free Coins (+30 Coins)',
                    ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _islemde ? null : _demoCoinEkle,
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: AppTheme.goldRich,
            ),
            label: Text(
              AppSettings.t(
                'Test / Demo Coin Ekle (+100 Coin)',
                'Add Test / Demo Coins (+100 Coins)',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.storefront_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppSettings.t(
                      'Coin Paketleri / Uygulama İçi Satın Alma (Yayın aşamasında aktif edilecek)',
                      'Coin Packs / In-App Purchases (Coming on release)',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
