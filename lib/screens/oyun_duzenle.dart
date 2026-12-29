import 'package:flutter/material.dart';

import '../models/oyun.dart';
import '../services/depo.dart';
import '../services/wiki_servisi.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';

class OyunDuzenle extends StatefulWidget {
  final Depo depo;
  final Oyun oyun;
  final bool gunlukMu;
  const OyunDuzenle({
    super.key,
    required this.depo,
    required this.oyun,
    this.gunlukMu = false,
  });

  @override
  State<OyunDuzenle> createState() => _OyunDuzenleState();
}

class _OyunDuzenleState extends State<OyunDuzenle> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ad;
  late final TextEditingController _tur;
  late final TextEditingController _yil;
  late final TextEditingController _gizle;
  late String _ozet;
  bool _yukleniyor = false;

  @override
  void initState() {
    super.initState();
    _ad = TextEditingController(text: widget.oyun.ad);
    _tur = TextEditingController(text: widget.oyun.tur);
    _yil = TextEditingController(text: widget.oyun.yil.toString());
    _gizle = TextEditingController(text: widget.oyun.gizle.join(', '));
    _ozet = widget.oyun.ozet;
  }

  @override
  void dispose() {
    _ad.dispose();
    _tur.dispose();
    _yil.dispose();
    _gizle.dispose();
    super.dispose();
  }

  List<String> _gizleListesi() => _gizle.text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  String _onizleme() {
    if (_ozet.isEmpty) {
      return AppSettings.t(
        'Özet henüz yok. Kaydedince Vikipedi\'den çekilecek.',
        'No summary yet. It will be fetched from Wikipedia on save.',
      );
    }
    return Oyun(
      id: '',
      ad: _ad.text.trim(),
      tur: '',
      yil: 0,
      ozet: _ozet,
      gizle: _gizleListesi(),
    ).gizliOzet;
  }

  Future<void> _kaydet() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ad = _ad.text.trim();
    final yil = int.parse(_yil.text.trim());

    setState(() => _yukleniyor = true);
    try {
      final bilgi = await WikiServisi.bilgiGetir(ad, yil: yil);
      if (!mounted) return;

      if (bilgi == null) {
        setState(() => _yukleniyor = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppSettings.t(
                'Vikipedi\'de bu adla madde bulunamadı ya da internet yok',
                'No Wikipedia entry found for this title or offline',
              ),
            ),
          ),
        );
        return;
      }

      final enBilgi = await WikiServisi.bilgiGetir(ad, yil: yil, dil: 'en');
      if (!mounted) return;

      final guncelOyun = Oyun(
        id: widget.oyun.id,
        ad: ad,
        tur: _tur.text.trim(),
        yil: yil,
        ozet: bilgi.ozet,
        ozetEn: enBilgi?.ozet ?? widget.oyun.ozetEn,
        kapakUrl: bilgi.kapakUrl ?? widget.oyun.kapakUrl,
        gizle: _gizleListesi(),
      );
      if (widget.gunlukMu) {
        await widget.depo.gunlukOyunGuncelle(guncelOyun);
      } else {
        await widget.depo.oyunGuncelle(guncelOyun);
      }

      if (mounted) Navigator.pop(context, true);
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      setState(() => _yukleniyor = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.mesaj)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _yukleniyor = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Oyun güncellenirken bir hata oluştu',
              'An error occurred while updating the game',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxYil = DateTime.now().year + 1;
    return Scaffold(
      appBar: AppBar(title: Text(AppSettings.t('Oyunu Düzenle', 'Edit Game'))),
      body: Center(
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
                    AppSettings.t('Oyunu Düzenle', 'Edit Game'),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.headerForeground,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _ad,
                        maxLength: 50,
                        onChanged: (_) => setState(() {}),
                        validator: (value) {
                          if ((value ?? '').trim().length < 2) {
                            return AppSettings.t(
                              'Oyun adı en az 2 karakter olmalı',
                              'Game name must be at least 2 characters',
                            );
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.sports_esports_outlined),
                          labelText: AppSettings.t('Oyun adı', 'Game name'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _tur,
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return AppSettings.t(
                              'Tür alanı gerekli',
                              'Genre is required',
                            );
                          }
                          return null;
                        },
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
                          final yil = int.tryParse((value ?? '').trim());
                          if (yil == null || yil < 1970 || yil > maxYil) {
                            return AppSettings.t(
                              '1970 ile $maxYil arasında geçerli bir yıl girin',
                              'Enter a valid year between 1970 and $maxYil',
                            );
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.calendar_today_outlined),
                          labelText: AppSettings.t(
                            'Çıkış yılı',
                            'Release year',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _gizle,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.visibility_off_outlined),
                          labelText: AppSettings.t(
                            'Ek gizlenecek kelimeler (isteğe bağlı, virgülle)',
                            'Additional words to hide (optional, comma-separated)',
                          ),
                          hintText: AppSettings.t(
                            'İsteğe bağlı ek kelimeler (özel isimler otomatik gizlenir)',
                            'Optional extra words (proper nouns are hidden automatically)',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppSettings.t('Önizleme (sansürlü)', 'Preview (censored)'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _onizleme(),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Kaynak: Türkçe Vikipedi, CC BY-SA 4.0',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _yukleniyor ? null : _kaydet,
                child: _yukleniyor
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(AppSettings.t('Kaydet', 'Save')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
