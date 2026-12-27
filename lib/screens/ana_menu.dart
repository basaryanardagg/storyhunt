import 'dart:async';
import 'package:flutter/material.dart';

import '../models/kullanici.dart';
import '../services/depo.dart';
import '../services/gunluk_oyun_servisi.dart';
import '../services/ses_servisi.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';
import 'giris_ekrani.dart';
import 'oyna_ekrani.dart';
import 'oyun_asamalari_ekrani.dart';
import 'oyun_yonetimi.dart';
import 'liderlik_tablosu_ekrani.dart';
import 'profil_ekrani.dart';
import 'puanlarim_ekrani.dart';

class AnaMenu extends StatefulWidget {
  final Depo depo;
  final Kullanici kullanici;
  const AnaMenu({super.key, required this.depo, required this.kullanici});

  @override
  State<AnaMenu> createState() => _AnaMenuState();
}

class _AnaMenuState extends State<AnaMenu> {
  late Kullanici _kullanici;
  Timer? _gunlukSayacTimer;
  Duration _geceYarisinaKalan = Duration.zero;

  @override
  void initState() {
    super.initState();
    _kullanici = widget.kullanici;
    _sayaciGuncelle();
    _kullaniciYenile();
  }

  @override
  void dispose() {
    _gunlukSayacTimer?.cancel();
    super.dispose();
  }

  bool get _bugunGunlukTamamlandi =>
      _kullanici.sonGunlukTarihi ==
      GunlukOyunServisi.tarihAnahtari(DateTime.now());

  Duration _kalanHesapla() {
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
    _gunlukSayacTimer?.cancel();
    _gunlukSayacTimer = null;
    if (_bugunGunlukTamamlandi) {
      _geceYarisinaKalan = _kalanHesapla();
      _gunlukSayacTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _geceYarisinaKalan = _kalanHesapla();
        });
      });
    }
  }

  Future<void> _kullaniciYenile() async {
    try {
      final k = await widget.depo.kullaniciGetir(widget.kullanici.uid);
      if (!mounted || k == null) return;
      setState(() => _kullanici = k);
      _sayaciGuncelle();
    } catch (_) {}
  }
  Future<void> _cikisYap(BuildContext context) async {
    await widget.depo.cikisYap();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => GirisEkrani(depo: widget.depo)),
      (route) => false,
    );
  }

  void _ayarlarAc(BuildContext menuContext) {
    showModalBottomSheet<void>(
      context: menuContext,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppSettings.isEnglish ? 'Settings' : 'Ayarlar',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 18),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.dark_mode),
                          title: Text(
                            AppSettings.isEnglish ? 'Dark mode' : 'Gece modu',
                          ),
                          value: AppSettings.isDarkMode,
                          onChanged: (value) {
                            SesServisi.tikla();
                            sheetSetState(() {});
                            AppSettings.setDarkMode(value);
                          },
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.volume_up_rounded),
                          title: Text(
                            AppSettings.isEnglish
                                ? 'Sound effects'
                                : 'Ses efektleri',
                          ),
                          value: AppSettings.isSoundEnabled,
                          onChanged: (value) {
                            sheetSetState(() {});
                            AppSettings.setSoundEnabled(value);
                            if (value) SesServisi.ipucuCal();
                          },
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.vibration_rounded),
                          title: Text(
                            AppSettings.isEnglish
                                ? 'Haptic feedback'
                                : 'Titreşim',
                          ),
                          value: AppSettings.isHapticsEnabled,
                          onChanged: (value) {
                            sheetSetState(() {});
                            AppSettings.setHapticsEnabled(value);
                            if (value) SesServisi.tikla();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppSettings.isEnglish ? 'Language' : 'Dil',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('Türkçe'),
                            ),
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('English'),
                            ),
                          ],
                          selected: {AppSettings.isEnglish},
                          onSelectionChanged: (selection) {
                            sheetSetState(() {});
                            AppSettings.setLocale(
                              selection.first ? 'en' : 'tr',
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _cikisYap(menuContext),
                    icon: const Icon(Icons.logout),
                    label: Text(
                      AppSettings.isEnglish ? 'Sign out' : 'Hesaptan çık',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _profilAvatar(BuildContext context, ColorScheme colorScheme) {
    return UserAvatar(
      username: _kullanici.kullaniciAdi,
      photoUrl: _kullanici.fotoUrl.isNotEmpty
          ? _kullanici.fotoUrl
          : widget.depo.mevcutFotoUrl,
      size: 92,
      tooltip: AppSettings.t('Profili Aç', 'Open Profile'),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ProfilEkrani(depo: widget.depo, kullanici: _kullanici),
          ),
        );
        await _kullaniciYenile();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themedContext = context;
    final themedColorScheme = Theme.of(themedContext).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppSettings.isEnglish ? 'Main Menu' : 'Ana Menü'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: AppSettings.isEnglish ? 'Settings' : 'Ayarlar',
            onPressed: () => _ayarlarAc(context),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            height: 176,
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 48),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _profilAvatar(themedContext, themedColorScheme),
                  if (!_kullanici.admin) ...[
                    const SizedBox(width: 12),
                    StreakFlameBadge(
                      streak: _kullanici.gunlukSeri,
                      onTap: () {
                        SesServisi.tikla();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _kullanici.gunlukSeri > 0
                                  ? AppSettings.t(
                                      '🔥 ${_kullanici.gunlukSeri} günlük seridesin! Her gün Günün Oyunu\'nu çözerek seriyi büyüt.',
                                      '🔥 You are on a ${_kullanici.gunlukSeri}-day streak! Solve the Daily Challenge each day to keep it alive.',
                                    )
                                  : AppSettings.t(
                                      'Serini başlatmak için bugünün Günün Oyunu\'nu çöz!',
                                      'Solve today\'s Daily Challenge to start your streak!',
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -34),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    child: Text(
                      AppSettings.isEnglish
                          ? 'Hello, ${widget.kullanici.kullaniciAdi}'
                          : 'Merhaba, ${widget.kullanici.kullaniciAdi}',
                      textAlign: TextAlign.center,
                      style: Theme.of(themedContext).textTheme.headlineMedium,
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
                  children: [
                    if (!widget.kullanici.admin) ...[
                      _MenuTile(
                        icon: Icons.play_arrow_rounded,
                        title: AppSettings.isEnglish ? 'Play' : 'Oyna',
                        featured: true,
                        onTap: () async {
                          SesServisi.tikla();
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OyunAsamalariEkrani(
                                depo: widget.depo,
                                kullanici: _kullanici,
                              ),
                            ),
                          );
                          await _kullaniciYenile();
                        },
                      ),
                      const SizedBox(height: 12),
                      _MenuTile(
                        icon: _bugunGunlukTamamlandi
                            ? Icons.check_circle_rounded
                            : Icons.auto_awesome_rounded,
                        title: _bugunGunlukTamamlandi
                            ? AppSettings.t(
                                'Günün Oyunu ✓ (${_sureMetni(_geceYarisinaKalan)})',
                                'Daily Done ✓ (${_sureMetni(_geceYarisinaKalan)})',
                              )
                            : AppSettings.t(
                                'Günün Oyunu (+12 Puan)',
                                'Daily Challenge (+12 Pts)',
                              ),
                        onTap: () async {
                          SesServisi.tikla();
                          if (_bugunGunlukTamamlandi) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppSettings.t(
                                    'Bugünün oyununu çözdün! 🔥 Seri: ${_kullanici.gunlukSeri} • Yeni oyun 00:00\'da.',
                                    'Today\'s challenge solved! 🔥 Streak: ${_kullanici.gunlukSeri} • Next at 00:00.',
                                  ),
                                ),
                              ),
                            );
                            return;
                          }
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OynaEkrani(
                                depo: widget.depo,
                                kullanici: _kullanici,
                                gunlukMod: true,
                              ),
                            ),
                          );
                          await _kullaniciYenile();
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    _MenuTile(
                      icon: Icons.emoji_events_rounded,
                      title: AppSettings.isEnglish ? 'My Scores' : 'Puanlarım',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PuanlarimEkrani(
                            depo: widget.depo,
                            kullanici: widget.kullanici,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _MenuTile(
                      icon: Icons.leaderboard_rounded,
                      title: AppSettings.isEnglish
                          ? 'Leaderboard'
                          : 'Liderlik Tablosu',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LiderlikTablosuEkrani(
                            depo: widget.depo,
                            kullanici: widget.kullanici,
                          ),
                        ),
                      ),
                    ),
                    if (widget.kullanici.admin) ...[
                      const SizedBox(height: 12),
                      _MenuTile(
                        icon: Icons.admin_panel_settings_rounded,
                        title: AppSettings.isEnglish
                            ? 'Game Management'
                            : 'Oyun Yönetimi',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OyunYonetimi(depo: widget.depo),
                          ),
                        ),
                      ),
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

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool featured;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.featured = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = featured
        ? colorScheme.primary
        : colorScheme.surfaceContainerLow;
    final fgColor = featured ? colorScheme.onPrimary : colorScheme.onSurface;
    final iconBg = featured
        ? (isDark ? AppTheme.midnight : AppTheme.gold).withValues(alpha: 0.18)
        : colorScheme.primaryContainer;
    final iconFg = featured
        ? (isDark ? AppTheme.midnight : AppTheme.gold)
        : colorScheme.onPrimaryContainer;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 84,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: featured
                  ? (isDark ? AppTheme.gold : AppTheme.indigoDeep)
                  : colorScheme.outlineVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: isDark ? 0.25 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: iconFg, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: fgColor),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: featured
                    ? fgColor.withValues(alpha: 0.85)
                    : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
