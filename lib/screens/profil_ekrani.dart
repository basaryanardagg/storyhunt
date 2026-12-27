import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/kullanici.dart';
import '../services/depo.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';
import 'giris_ekrani.dart';

class ProfilEkrani extends StatefulWidget {
  final Depo depo;
  final Kullanici kullanici;
  final bool saltOkunur;

  const ProfilEkrani({
    super.key,
    required this.depo,
    required this.kullanici,
    this.saltOkunur = false,
  });

  @override
  State<ProfilEkrani> createState() => _ProfilEkraniState();
}

class _ProfilEkraniState extends State<ProfilEkrani> {
  final _arkadasFormKey = GlobalKey<FormState>();
  final _arkadasKoduCtrl = TextEditingController();
  bool _yukleniyor = true;
  bool _siliniyor = false;
  bool _istekGonderiliyor = false;
  bool _fotoYukleniyor = false;
  late Kullanici _guncel;
  List<Kullanici> _arkadaslar = [];
  List<Kullanici> _gelenIstekler = [];
  late DateTime _seciliAy;
  DateTime? _seciliGun;

  static const _aylarTamTr = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];
  static const _aylarTamEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _aylarKisaTr = [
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
  static const _aylarKisaEn = [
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

  @override
  void initState() {
    super.initState();
    final simdi = DateTime.now();
    _seciliAy = DateTime(simdi.year, simdi.month);
    _guncel = widget.kullanici;
    _verileriYukle();
  }

  @override
  void dispose() {
    _arkadasKoduCtrl.dispose();
    super.dispose();
  }

  Future<void> _verileriYukle() async {
    try {
      final k = await widget.depo.kullaniciGetir(widget.kullanici.uid);
      final guncel = k ?? widget.kullanici;
      if (widget.saltOkunur) {
        if (!mounted) return;
        setState(() {
          _guncel = guncel;
          _yukleniyor = false;
        });
        return;
      }
      final durum = await widget.depo.arkadasDurumuGetir(guncel.uid);
      if (!mounted) return;
      setState(() {
        _guncel = guncel;
        _arkadaslar = durum.arkadaslar;
        _gelenIstekler = durum.gelenIstekler;
        _yukleniyor = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _yukleniyor = false);
    }
  }

  String _tarihAnahtari(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  String _tarihEtiketi(DateTime d) {
    final ay = AppSettings.isEnglish
        ? _aylarKisaEn[d.month - 1]
        : _aylarKisaTr[d.month - 1];
    return '${d.day} $ay ${d.year}';
  }

  String _ayYilEtiketi(DateTime ay) {
    final ad = AppSettings.isEnglish
        ? _aylarTamEn[ay.month - 1]
        : _aylarTamTr[ay.month - 1];
    return '$ad ${ay.year}';
  }

  bool get _sonrakiAyAcik {
    final simdi = DateTime.now();
    return _seciliAy.year < simdi.year ||
        (_seciliAy.year == simdi.year && _seciliAy.month < simdi.month);
  }

  void _ayDegistir(int fark) {
    final yeni = DateTime(_seciliAy.year, _seciliAy.month + fark);
    final simdi = DateTime.now();
    if (yeni.year > simdi.year ||
        (yeni.year == simdi.year && yeni.month > simdi.month)) {
      return;
    }
    setState(() {
      _seciliAy = yeni;
      _seciliGun = null;
    });
  }

  Future<void> _aySeciciAc() async {
    final simdi = DateTime.now();
    var seciliYil = _seciliAy.year;

    final sonuc = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final colorScheme = Theme.of(context).colorScheme;
          return AlertDialog(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => setDialogState(() => seciliYil--),
                ),
                Text(
                  '$seciliYil',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: seciliYil < simdi.year
                      ? () => setDialogState(() => seciliYil++)
                      : null,
                ),
              ],
            ),
            content: SizedBox(
              width: 300,
              child: GridView.builder(
                shrinkWrap: true,
                itemCount: 12,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.1,
                ),
                itemBuilder: (context, index) {
                  final ayNo = index + 1;
                  final gelecek =
                      seciliYil > simdi.year ||
                      (seciliYil == simdi.year && ayNo > simdi.month);
                  final secili =
                      seciliYil == _seciliAy.year && ayNo == _seciliAy.month;
                  final ad = AppSettings.isEnglish
                      ? _aylarKisaEn[index]
                      : _aylarKisaTr[index];
                  return Material(
                    color: secili
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: gelecek
                          ? null
                          : () => Navigator.of(
                              ctx,
                            ).pop(DateTime(seciliYil, ayNo)),
                      child: Center(
                        child: Text(
                          ad,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: gelecek
                                    ? colorScheme.onSurfaceVariant.withValues(
                                        alpha: 0.4,
                                      )
                                    : secili
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                              ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(AppSettings.t('Kapat', 'Close')),
              ),
            ],
          );
        },
      ),
    );

    if (sonuc != null && mounted) {
      setState(() {
        _seciliAy = sonuc;
        _seciliGun = null;
      });
    }
  }

  Color _aktiflikRengi(int sayi, ColorScheme colorScheme, bool isDark) {
    if (sayi <= 0) {
      return isDark
          ? AppTheme.midnightHighest.withValues(alpha: 0.75)
          : colorScheme.surfaceContainerHigh;
    }
    if (sayi == 1) {
      return AppTheme.gold.withValues(alpha: isDark ? 0.30 : 0.34);
    }
    if (sayi == 2) {
      return AppTheme.gold.withValues(alpha: isDark ? 0.54 : 0.58);
    }
    if (sayi <= 4) {
      return AppTheme.goldRich;
    }
    return AppTheme.gold;
  }

  Future<void> _koduKopyala() async {
    await Clipboard.setData(ClipboardData(text: _guncel.arkadasKodu));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppSettings.t(
            'Oyuncu ID kopyalandı: ${_guncel.arkadasKodu}',
            'Player ID copied: ${_guncel.arkadasKodu}',
          ),
        ),
      ),
    );
  }

  Future<void> _arkadasEkle() async {
    if (!(_arkadasFormKey.currentState?.validate() ?? false)) return;
    final kod = _arkadasKoduCtrl.text.trim();
    setState(() => _istekGonderiliyor = true);
    try {
      final mesaj = await widget.depo.arkadaslikIstegiGonder(_guncel.uid, kod);
      _arkadasKoduCtrl.clear();
      await _verileriYukle();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mesaj)));
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mesaj)));
    } finally {
      if (mounted) setState(() => _istekGonderiliyor = false);
    }
  }

  Future<void> _istegiKabulEt(Kullanici gonderen) async {
    try {
      await widget.depo.arkadaslikKabulEt(_guncel.uid, gonderen.uid);
      await _verileriYukle();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              '${gonderen.kullaniciAdi} arkadaş listene eklendi',
              '${gonderen.kullaniciAdi} added to your friends',
            ),
          ),
        ),
      );
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mesaj)));
    }
  }

  Future<void> _istegiReddet(Kullanici gonderen) async {
    try {
      await widget.depo.arkadaslikReddet(_guncel.uid, gonderen.uid);
      await _verileriYukle();
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mesaj)));
    }
  }

  Future<void> _arkadasiSilOnay(Kullanici arkadas) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppSettings.t('Arkadaşı Çıkar', 'Remove Friend')),
        content: Text(
          AppSettings.t(
            '${arkadas.kullaniciAdi} arkadaş listenden çıkarılsın mı?',
            'Remove ${arkadas.kullaniciAdi} from your friends list?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppSettings.t('İptal', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: AppTheme.ivory,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppSettings.t('Çıkar', 'Remove')),
          ),
        ],
      ),
    );
    if (onay != true || !mounted) return;
    try {
      await widget.depo.arkadasSil(_guncel.uid, arkadas.uid);
      await _verileriYukle();
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mesaj)));
    }
  }

  Future<void> _hesabiSilOnay() async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppSettings.t('Hesabı Sil', 'Delete Account')),
        content: Text(
          AppSettings.t(
            'Hesabın, tüm puanların ve çözdüğün oyun kayıtları kalıcı olarak silinecek. Bu işlem geri alınamaz. Devam etmek istiyor musun?',
            'Your account, all scores, and solved game history will be permanently deleted. This action cannot be undone. Do you want to continue?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppSettings.t('İptal', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: AppTheme.ivory,
              minimumSize: const Size(110, 44),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppSettings.t('Hesabı Sil', 'Delete Account')),
          ),
        ],
      ),
    );

    if (onay != true || !mounted) return;

    setState(() => _siliniyor = true);
    try {
      await widget.depo.hesabiSil();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => GirisEkrani(depo: widget.depo)),
        (_) => false,
      );
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      setState(() => _siliniyor = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mesaj)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _siliniyor = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Hesap silinirken bir hata oluştu.',
              'An error occurred while deleting the account.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _fotoSecVeYukle() async {
    if (_fotoYukleniyor || widget.saltOkunur) return;
    try {
      final secilen = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 75,
      );
      if (secilen == null || !mounted) return;

      setState(() => _fotoYukleniyor = true);
      final bytes = await secilen.readAsBytes();
      final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      await widget.depo.profilFotoGuncelle(_guncel.uid, dataUrl);
      await _verileriYukle();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Profil fotoğrafı güncellendi',
              'Profile photo updated',
            ),
          ),
        ),
      );
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mesaj)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Fotoğraf seçilirken bir hata oluştu',
              'An error occurred while selecting the photo',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _fotoYukleniyor = false);
    }
  }

  Widget _profilAvatar(BuildContext context, ColorScheme colorScheme) {
    final fotoUrl = _guncel.fotoUrl.isNotEmpty
        ? _guncel.fotoUrl
        : (widget.saltOkunur ? null : widget.depo.mevcutFotoUrl);

    final avatar = UserAvatar(
      username: _guncel.kullaniciAdi,
      photoUrl: fotoUrl,
      size: 108,
      onTap: widget.saltOkunur ? null : _fotoSecVeYukle,
      tooltip: widget.saltOkunur
          ? null
          : AppSettings.t('Fotoğrafı Değiştir', 'Change Photo'),
    );

    if (widget.saltOkunur) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Material(
            color: AppTheme.gold,
            shape: const CircleBorder(),
            elevation: 4,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _fotoYukleniyor ? null : _fotoSecVeYukle,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.midnight,
                    width: 2.2,
                  ),
                ),
                child: _fotoYukleniyor
                    ? const Padding(
                        padding: EdgeInsets.all(7),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.midnight,
                        ),
                      )
                    : const Icon(
                        Icons.camera_alt_rounded,
                        size: 17,
                        color: AppTheme.midnight,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _aktiflikKarti(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final simdi = DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    final ayIlkGun = DateTime(_seciliAy.year, _seciliAy.month, 1);
    final ayGunSayisi = DateTime(_seciliAy.year, _seciliAy.month + 1, 0).day;
    final baslangicBosluk = ayIlkGun.weekday - 1;
    final satirSayisi = ((baslangicBosluk + ayGunSayisi) / 7).ceil();

    var aylikToplam = 0;
    for (var gun = 1; gun <= ayGunSayisi; gun++) {
      final d = DateTime(_seciliAy.year, _seciliAy.month, gun);
      aylikToplam += _guncel.gunlukAktiflik[_tarihAnahtari(d)] ?? 0;
    }

    final gunBasliklari = AppSettings.isEnglish
        ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        : const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

    final seciliSayi = _seciliGun == null
        ? null
        : (_guncel.gunlukAktiflik[_tarihAnahtari(_seciliGun!)] ?? 0);

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppSettings.t('Aylık Aktiflik', 'Monthly Activity'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppSettings.t(
                        'Bu ayda çözülen oyun: $aylikToplam',
                        'Games solved this month: $aylikToplam',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded),
                tooltip: AppSettings.t('Önceki Ay', 'Previous Month'),
                onPressed: () => _ayDegistir(-1),
              ),
              InkWell(
                onTap: _aySeciciAc,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _ayYilEtiketi(_seciliAy),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colorScheme.onPrimaryContainer),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 18,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded),
                tooltip: AppSettings.t('Sonraki Ay', 'Next Month'),
                onPressed: _sonrakiAyAcik ? () => _ayDegistir(1) : null,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final gun in gunBasliklari)
                Expanded(
                  child: Text(
                    gun,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var satir = 0; satir < satirSayisi; satir++)
            Row(
              children: [
                for (var sutun = 0; sutun < 7; sutun++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final idx = satir * 7 + sutun;
                        final gunNo = idx - baslangicBosluk + 1;
                        if (gunNo < 1 || gunNo > ayGunSayisi) {
                          return const Padding(
                            padding: EdgeInsets.all(4),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: SizedBox.shrink(),
                            ),
                          );
                        }
                        final tarih = DateTime(
                          _seciliAy.year,
                          _seciliAy.month,
                          gunNo,
                        );
                        final gelecekGun = tarih.isAfter(bugun);
                        final sayi =
                            _guncel.gunlukAktiflik[_tarihAnahtari(tarih)] ?? 0;
                        final bugunMu =
                            tarih.year == bugun.year &&
                            tarih.month == bugun.month &&
                            tarih.day == bugun.day;
                        final seciliMi =
                            _seciliGun != null &&
                            _tarihAnahtari(_seciliGun!) ==
                                _tarihAnahtari(tarih);
                        final mesaj = AppSettings.t(
                          '${_tarihEtiketi(tarih)}: $sayi oyun çözüldü',
                          '${_tarihEtiketi(tarih)}: $sayi games solved',
                        );

                        return Padding(
                          padding: const EdgeInsets.all(4),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Tooltip(
                              message: mesaj,
                              child: GestureDetector(
                                onTap: gelecekGun
                                    ? null
                                    : () => setState(() => _seciliGun = tarih),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  decoration: BoxDecoration(
                                    color: gelecekGun
                                        ? _aktiflikRengi(
                                            0,
                                            colorScheme,
                                            isDark,
                                          ).withValues(alpha: 0.4)
                                        : _aktiflikRengi(
                                            sayi,
                                            colorScheme,
                                            isDark,
                                          ),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: seciliMi
                                          ? AppTheme.cyanGlow
                                          : bugunMu
                                          ? AppTheme.gold
                                          : colorScheme.outlineVariant
                                                .withValues(alpha: 0.6),
                                      width: seciliMi || bugunMu ? 1.8 : 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  _seciliGun == null
                      ? AppSettings.t(
                          'Detay için bir güne dokun',
                          'Tap a day for details',
                        )
                      : AppSettings.t(
                          '${_tarihEtiketi(_seciliGun!)} • $seciliSayi oyun',
                          '${_tarihEtiketi(_seciliGun!)} • $seciliSayi games',
                        ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Text(
                AppSettings.t('Az', 'Less'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
              const SizedBox(width: 6),
              for (final seviye in const [0, 1, 2, 3, 5])
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: _aktiflikRengi(seviye, colorScheme, isDark),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                      width: 0.8,
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              Text(
                AppSettings.t('Çok', 'More'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _arkadaslarKarti(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.group_rounded, color: AppTheme.goldRich),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppSettings.t(
                    'Arkadaşlar (${_arkadaslar.length})',
                    'Friends (${_arkadaslar.length})',
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Form(
            key: _arkadasFormKey,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _arkadasKoduCtrl,
                    textCapitalization: TextCapitalization.characters,
                    validator: (value) {
                      final temiz = (value ?? '')
                          .trim()
                          .toUpperCase()
                          .replaceAll(' ', '');
                      if (temiz.isEmpty) {
                        return AppSettings.t(
                          'Oyuncu ID boş olamaz',
                          'Player ID cannot be empty',
                        );
                      }
                      final desen = RegExp(r'^(SH-)?[A-Z0-9]{6}$');
                      if (!desen.hasMatch(temiz)) {
                        return AppSettings.t(
                          'Örnek format: SH-ABC123',
                          'Example format: SH-ABC123',
                        );
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: AppSettings.t(
                        'Oyuncu ID (ör. SH-ABC123)',
                        'Player ID (e.g. SH-ABC123)',
                      ),
                      prefixIcon: const Icon(Icons.person_add_alt_1_rounded),
                    ),
                    onFieldSubmitted: (_) => _arkadasEkle(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(84, 54),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: _istekGonderiliyor ? null : _arkadasEkle,
                  child: _istekGonderiliyor
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(AppSettings.t('Ekle', 'Add')),
                ),
              ],
            ),
          ),
          if (_gelenIstekler.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              AppSettings.t(
                'Gelen Arkadaşlık İstekleri (${_gelenIstekler.length})',
                'Incoming Friend Requests (${_gelenIstekler.length})',
              ),
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: AppTheme.goldRich),
            ),
            const SizedBox(height: 8),
            for (final istek in _gelenIstekler)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.goldRich.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: colorScheme.primaryContainer,
                      child: Text(
                        istek.kullaniciAdi.isEmpty
                            ? '?'
                            : istek.kullaniciAdi.substring(0, 1).toUpperCase(),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            istek.kullaniciAdi,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            istek.arkadasKodu,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.check_circle_rounded,
                        color: AppTheme.successLight,
                      ),
                      tooltip: AppSettings.t('Kabul Et', 'Accept'),
                      onPressed: () => _istegiKabulEt(istek),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.cancel_rounded,
                        color: AppTheme.error,
                      ),
                      tooltip: AppSettings.t('Reddet', 'Decline'),
                      onPressed: () => _istegiReddet(istek),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 14),
          if (_arkadaslar.isEmpty)
            Text(
              AppSettings.t(
                'Henüz arkadaşın yok. Yukarıdaki ID ile arkadaş ekleyebilirsin.',
                'No friends yet. Add friends using their Player ID above.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            for (final arkadas in _arkadaslar)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfilEkrani(
                          depo: widget.depo,
                          kullanici: arkadas,
                          saltOkunur: true,
                        ),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            username: arkadas.kullaniciAdi,
                            photoUrl: arkadas.fotoUrl,
                            size: 40,
                            showRing: false,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  arkadas.kullaniciAdi,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  '${arkadas.puan} ${AppSettings.t('Puan', 'Pts')} • '
                                  '${arkadas.cozulenOyunlar.length} ${AppSettings.t('Oyun', 'Games')}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 22,
                              color: AppTheme.error,
                            ),
                            tooltip: AppSettings.t(
                              'Arkadaşlıktan Sil',
                              'Remove Friend',
                            ),
                            onPressed: () => _arkadasiSilOnay(arkadas),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppSettings.t('Profil', 'Profile')),
        centerTitle: true,
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _verileriYukle,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  GradientHeader(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 26),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _profilAvatar(context, colorScheme),
                              if (!_guncel.admin) ...[
                                const SizedBox(width: 12),
                                StreakFlameBadge(streak: _guncel.gunlukSeri),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _guncel.kullaniciAdi,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: AppTheme.headerForeground),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_guncel.puan} ${AppSettings.t('Puan', 'Score')} • '
                            '${_guncel.cozulenOyunlar.length} ${AppSettings.t('Oyun', 'Games')}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppTheme.gold),
                          ),
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: _koduKopyala,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.midnightSurface.withValues(
                                  alpha: 0.72,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppTheme.gold.withValues(alpha: 0.65),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'ID: ${_guncel.arkadasKodu}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: AppTheme.headerForeground,
                                          letterSpacing: 0.6,
                                        ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.copy_rounded,
                                    size: 15,
                                    color: AppTheme.gold,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _aktiflikKarti(context),
                            if (!widget.saltOkunur) ...[
                              const SizedBox(height: 16),
                              _arkadaslarKarti(context),
                              const SizedBox(height: 20),
                              OutlinedButton.icon(
                                onPressed: _siliniyor ? null : _hesabiSilOnay,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.error,
                                  side: BorderSide(
                                    color: AppTheme.error.withValues(
                                      alpha: 0.65,
                                    ),
                                    width: 1.5,
                                  ),
                                ),
                                icon: _siliniyor
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppTheme.error,
                                        ),
                                      )
                                    : const Icon(Icons.delete_forever_rounded),
                                label: Text(
                                  _siliniyor
                                      ? AppSettings.t(
                                          'Hesap Siliniyor...',
                                          'Deleting Account...',
                                        )
                                      : AppSettings.t(
                                          'Hesabı Sil',
                                          'Delete Account',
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
            ),
    );
  }
}
