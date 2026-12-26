import 'package:flutter/material.dart';

import '../models/kullanici.dart';
import '../models/oyun.dart';
import '../services/depo.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';

class PuanlarimEkrani extends StatefulWidget {
  final Depo depo;
  final Kullanici kullanici;

  const PuanlarimEkrani({
    super.key,
    required this.depo,
    required this.kullanici,
  });

  @override
  State<PuanlarimEkrani> createState() => _PuanlarimEkraniState();
}

class _PuanlarimEkraniState extends State<PuanlarimEkrani> {
  bool _yukleniyor = true;
  String? _hata;
  late Kullanici _guncel;
  List<Oyun> _oyunlar = [];

  @override
  void initState() {
    super.initState();
    _guncel = widget.kullanici;
    _verileriYukle();
  }

  Future<void> _verileriYukle() async {
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final sonuclar = await Future.wait([
        widget.depo.kullaniciGetir(widget.kullanici.uid),
        widget.depo.oyunlar(),
      ]);
      if (!mounted) return;

      final guncel = sonuclar[0] as Kullanici?;
      final oyunlar = sonuclar[1] as List<Oyun>;

      setState(() {
        _guncel = guncel ?? widget.kullanici;
        _oyunlar = oyunlar.where((o) => o.ozet.isNotEmpty).toList();
        _yukleniyor = false;
      });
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
          'Veriler yüklenemedi. İnternet bağlantınızı kontrol edin.',
          'Failed to load data. Please check your internet connection.',
        );
        _yukleniyor = false;
      });
    }
  }

  void _hikayeGoster(Oyun oyun) {
    final colorScheme = Theme.of(context).colorScheme;
    final hikaye =
        (AppSettings.isEnglish && oyun.ozetEn.trim().isNotEmpty)
            ? oyun.ozetEn
            : oyun.ozet;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          builder: (context, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.gold, AppTheme.cyanGlow],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    children: [
                      if (oyun.kapakUrl.trim().isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.network(
                            oyun.kapakUrl,
                            height: 190,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        oyun.ad,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 10),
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
                            label: Text('${oyun.yil}'),
                          ),
                          if (oyun.tur.trim().isNotEmpty)
                            Chip(
                              avatar: const Icon(
                                Icons.category_rounded,
                                size: 16,
                                color: AppTheme.goldRich,
                              ),
                              label: Text(oyun.tur),
                            ),
                          Chip(
                            avatar: Icon(
                              Icons.lock_open_rounded,
                              size: 16,
                              color: colorScheme.tertiary,
                            ),
                            label: Text(
                              AppSettings.t(
                                'Sansürsüz Hikaye',
                                'Uncensored Story',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 28),
                      Text(
                        hikaye,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyLarge?.copyWith(height: 1.65),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(AppSettings.t('Kapat', 'Close')),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cozulenOyunlar = _oyunlar
        .where((o) => _guncel.cozulenOyunlar.contains(o.id))
        .toList();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppSettings.t('Puanlarım', 'My Scores')),
        centerTitle: true,
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : _hata != null
          ? ErrorRetryView(message: _hata!, onRetry: _verileriYukle)
          : ListView(
              padding: EdgeInsets.zero,
              children: [
                GradientHeader(
                  height: 176,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          AppSettings.t('Puanlarım', 'My Scores'),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: AppTheme.headerForeground),
                        ),
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -56),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: AppCard(
                          padding: const EdgeInsets.all(22),
                          child: Row(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppTheme.goldRich.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  Icons.emoji_events_rounded,
                                  size: 32,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${_guncel.puan} ${AppSettings.t('Puan', 'Score')}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.headlineMedium,
                                    ),
                                    Text(
                                      AppSettings.t(
                                        'Çözülen oyun: ${cozulenOyunlar.length} / ${_oyunlar.length}',
                                        'Solved games: ${cozulenOyunlar.length} / ${_oyunlar.length}',
                                      ),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppSettings.t('Çözdüğün Oyunlar', 'Solved Games'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppSettings.t(
                              'Sansürsüz hikayesini okumak için bir oyuna dokun.',
                              'Tap a game to read its uncensored story.',
                            ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          if (cozulenOyunlar.isEmpty)
                            AppCard(
                              padding: const EdgeInsets.all(20),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      AppSettings.t(
                                        'Henüz çözdüğün bir oyun yok.',
                                        'You have not solved any games yet.',
                                      ),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            for (final oyun in cozulenOyunlar) ...[
                              AppCard(
                                padding: EdgeInsets.zero,
                                onTap: () => _hikayeGoster(oyun),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  leading: Icon(
                                    Icons.check_circle_rounded,
                                    color: colorScheme.tertiary,
                                  ),
                                  title: Text(
                                    oyun.ad,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  subtitle: Text(
                                    '${oyun.yil}${oyun.tur.isNotEmpty ? ' • ${oyun.tur}' : ''}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  trailing: Icon(
                                    Icons.menu_book_rounded,
                                    color: AppTheme.goldRich,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
