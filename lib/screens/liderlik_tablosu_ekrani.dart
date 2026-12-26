import 'package:flutter/material.dart';

import '../models/kullanici.dart';
import '../services/depo.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';

class LiderlikTablosuEkrani extends StatefulWidget {
  final Depo depo;
  final Kullanici kullanici;

  const LiderlikTablosuEkrani({
    super.key,
    required this.depo,
    required this.kullanici,
  });

  @override
  State<LiderlikTablosuEkrani> createState() => _LiderlikTablosuEkraniState();
}

class _LiderlikTablosuEkraniState extends State<LiderlikTablosuEkrani> {
  bool _yukleniyor = true;
  String? _hata;
  late Kullanici _guncel;
  List<Kullanici> _oyuncular = [];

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
        widget.depo.kullanicilar(),
      ]);
      if (!mounted) return;

      final guncel = sonuclar[0] as Kullanici?;
      final tumKullanicilar = sonuclar[1] as List<Kullanici>;

      final oyuncular = tumKullanicilar.where((k) => !k.admin).toList()
        ..sort((a, b) {
          final puanFark = b.puan.compareTo(a.puan);
          if (puanFark != 0) return puanFark;
          return b.cozulenOyunlar.length.compareTo(a.cozulenOyunlar.length);
        });

      setState(() {
        _guncel = guncel ?? widget.kullanici;
        _oyuncular = oyuncular;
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
          'Liderlik tablosu yüklenemedi. İnternet bağlantınızı kontrol edin.',
          'Failed to load leaderboard. Please check your internet connection.',
        );
        _yukleniyor = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final ilkUc = _oyuncular.take(3).toList();
    final digerleri = _oyuncular.length > 3 ? _oyuncular.sublist(3) : <Kullanici>[];
    final benimIndeks = _oyuncular.indexWhere((k) => k.uid == _guncel.uid);
    final benimSiram = benimIndeks >= 0 ? benimIndeks + 1 : null;
    final alttaGoster = !_guncel.admin && benimSiram != null && benimSiram > 3;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppSettings.t('Liderlik Tablosu', 'Leaderboard')),
        centerTitle: true,
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : _hata != null
          ? ErrorRetryView(message: _hata!, onRetry: _verileriYukle)
          : _oyuncular.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: AppCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.leaderboard_rounded,
                        size: 48,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppSettings.t(
                          'Henüz sıralamada oyuncu yok.',
                          'No players on the leaderboard yet.',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _verileriYukle,
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        GradientHeader(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 26),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: Column(
                                children: [
                                  Text(
                                    AppSettings.t(
                                      'En İyi Oyuncular',
                                      'Top Players',
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: AppTheme.gold,
                                          letterSpacing: 0.4,
                                        ),
                                  ),
                                  const SizedBox(height: 18),
                                  _PodiumSection(
                                    topThree: ilkUc,
                                    currentUid: _guncel.uid,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (digerleri.isNotEmpty)
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppSettings.t(
                                        'Diğer Sıralamalar',
                                        'Other Rankings',
                                      ),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 10),
                                    for (var i = 0; i < digerleri.length; i++)
                                      _RankRowCard(
                                        rank: i + 4,
                                        player: digerleri[i],
                                        selected:
                                            digerleri[i].uid == _guncel.uid,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (alttaGoster)
                  _MyRankFooter(
                    rank: benimSiram,
                    totalPlayers: _oyuncular.length,
                    player: _oyuncular[benimIndeks],
                  ),
              ],
            ),
    );
  }
}

class _PodiumSection extends StatelessWidget {
  final List<Kullanici> topThree;
  final String currentUid;

  const _PodiumSection({required this.topThree, required this.currentUid});

  @override
  Widget build(BuildContext context) {
    final first = topThree.isNotEmpty ? topThree[0] : null;
    final second = topThree.length > 1 ? topThree[1] : null;
    final third = topThree.length > 2 ? topThree[2] : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: second == null
              ? const SizedBox.shrink()
              : _PodiumColumn(
                  rank: 2,
                  player: second,
                  pedestalHeight: 74,
                  accentColor: const Color(0xFFC9D1DF),
                  isCurrentUser: second.uid == currentUid,
                ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: first == null
              ? const SizedBox.shrink()
              : _PodiumColumn(
                  rank: 1,
                  player: first,
                  pedestalHeight: 102,
                  accentColor: AppTheme.gold,
                  isCurrentUser: first.uid == currentUid,
                ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: third == null
              ? const SizedBox.shrink()
              : _PodiumColumn(
                  rank: 3,
                  player: third,
                  pedestalHeight: 56,
                  accentColor: const Color(0xFFCD8546),
                  isCurrentUser: third.uid == currentUid,
                ),
        ),
      ],
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  final int rank;
  final Kullanici player;
  final double pedestalHeight;
  final Color accentColor;
  final bool isCurrentUser;

  const _PodiumColumn({
    required this.rank,
    required this.player,
    required this.pedestalHeight,
    required this.accentColor,
    required this.isCurrentUser,
  });

  @override
  Widget build(BuildContext context) {
    final initial = player.kullaniciAdi.isEmpty
        ? '?'
        : player.kullaniciAdi.substring(0, 1).toUpperCase();
    final avatarSize = rank == 1 ? 64.0 : 52.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rank == 1)
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Icon(
              Icons.workspace_premium_rounded,
              color: AppTheme.gold,
              size: 28,
            ),
          ),
        Container(
          width: avatarSize,
          height: avatarSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.midnightSurface,
            border: Border.all(color: accentColor, width: rank == 1 ? 3 : 2.2),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.32),
                blurRadius: 14,
              ),
            ],
          ),
          child: Text(
            initial,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: accentColor,
              fontSize: rank == 1 ? 24 : 20,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          player.kullaniciAdi,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: isCurrentUser ? AppTheme.gold : AppTheme.headerForeground,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${player.puan} ${AppSettings.t('Puan', 'Pts')}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: accentColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          height: pedestalHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accentColor.withValues(alpha: 0.30),
                accentColor.withValues(alpha: 0.10),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '$rank.',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _RankRowCard extends StatelessWidget {
  final int rank;
  final Kullanici player;
  final bool selected;

  const _RankRowCard({
    required this.rank,
    required this.player,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.goldRich : colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.gold.withValues(alpha: 0.22)
                    : colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$rank.',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: selected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.kullaniciAdi,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    AppSettings.t(
                      'Çözülen oyun: ${player.cozulenOyunlar.length}',
                      'Solved games: ${player.cozulenOyunlar.length}',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Text(
              '${player.puan} ${AppSettings.t('Puan', 'Score')}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _MyRankFooter extends StatelessWidget {
  final int rank;
  final int totalPlayers;
  final Kullanici player;

  const _MyRankFooter({
    required this.rank,
    required this.totalPlayers,
    required this.player,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(
            color: AppTheme.goldRich.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.midnight.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.goldRich.withValues(alpha: 0.7),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      '#$rank',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppSettings.t(
                            'Senin Sıran: $rank. / $totalPlayers',
                            'Your Rank: #$rank of $totalPlayers',
                          ),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          player.kullaniciAdi,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${player.puan} ${AppSettings.t('Puan', 'Score')}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.goldRich,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
