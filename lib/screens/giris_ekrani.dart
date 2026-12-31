import 'dart:async';

import 'package:flutter/material.dart';

import '../models/kullanici.dart';
import '../services/depo.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';
import 'ana_menu.dart';
import 'kayit_ekrani.dart';
import 'sifre_sifirlama_ekrani.dart';

class GirisEkrani extends StatefulWidget {
  final Depo depo;
  const GirisEkrani({super.key, required this.depo});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _formKey = GlobalKey<FormState>();
  final _ad = TextEditingController();
  final _sifre = TextEditingController();
  String? _hata;
  bool _oturumKontrolEdiliyor = true;
  bool _sifreGizli = true;
  bool _yukleniyor = false;
  int _basarisizDeneme = 0;
  int _kalanSaniye = 0;
  Timer? _kilitTimer;

  static const _maxDeneme = 5;
  static const _kilitSuresi = 30;

  bool get _kilitli => _kalanSaniye > 0;

  @override
  void initState() {
    super.initState();
    _oturumKontrol();
  }

  @override
  void dispose() {
    _kilitTimer?.cancel();
    _ad.dispose();
    _sifre.dispose();
    super.dispose();
  }

  Future<void> _oturumKontrol() async {
    try {
      final k = await widget.depo.oturumuGetir();
      if (!mounted) return;
      if (k != null) {
        _anaMenuyeGit(k);
        return;
      }
      setState(() => _oturumKontrolEdiliyor = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _oturumKontrolEdiliyor = false);
    }
  }

  void _kilitle() {
    _kilitTimer?.cancel();
    setState(() => _kalanSaniye = _kilitSuresi);
    _kilitTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_kalanSaniye <= 1) {
        timer.cancel();
        setState(() {
          _kalanSaniye = 0;
          _basarisizDeneme = 0;
          _hata = null;
        });
      } else {
        setState(() => _kalanSaniye--);
      }
    });
  }

  Future<void> _islemYap(Future<Kullanici> Function() islem) async {
    if (_kilitli) return;
    setState(() {
      _yukleniyor = true;
      _hata = null;
    });
    try {
      final k = await islem();
      if (!mounted) return;
      _basarisizDeneme = 0;
      _kilitTimer?.cancel();
      _anaMenuyeGit(k);
    } on EpostaDogrulanmadiHatasi {
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => KayitEkrani(
            depo: widget.depo,
            dogrulamaModu: true,
            baslangicEposta: _ad.text.trim().contains('@')
                ? _ad.text.trim().toLowerCase()
                : null,
          ),
        ),
      );
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      _basarisizDeneme++;
      if (_basarisizDeneme >= _maxDeneme) {
        _kilitle();
      } else {
        setState(() => _hata = e.mesaj);
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _girisYap() async {
    if (!_formKey.currentState!.validate()) return;
    await _islemYap(() => widget.depo.girisYap(_ad.text.trim(), _sifre.text));
  }

  void _kayitOl() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => KayitEkrani(depo: widget.depo)),
    );
  }

  void _sifremiUnuttum() {
    final mevcut = _ad.text.trim();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SifreSifirlamaEkrani(
          depo: widget.depo,
          baslangicEposta: mevcut.contains('@') ? mevcut : null,
        ),
      ),
    );
  }

  void _googleIleGiris() => _islemYap(() => widget.depo.googleIleGiris());

  void _anaMenuyeGit(Kullanici k) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AnaMenu(depo: widget.depo, kullanici: k),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_oturumKontrolEdiliyor) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GradientHeader(
                    height: 256,
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 52),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 116,
                            height: 116,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.gold.withValues(alpha: 0.32),
                                  blurRadius: 24,
                                  spreadRadius: 2,
                                ),
                                BoxShadow(
                                  color:
                                      AppTheme.cyanGlow.withValues(alpha: 0.22),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/storyhunt_logo.png',
                                width: 116,
                                height: 116,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'StoryHunt',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: AppTheme.headerForeground),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -30),
                    child: AppCard(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _ad,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                final girdi = (value ?? '').trim();
                                if (girdi.isEmpty) {
                                  return AppSettings.t(
                                    'Kullanıcı adı veya e-posta gerekli',
                                    'Username or email is required',
                                  );
                                }
                                if (girdi.contains('@')) {
                                  if (!RegExp(
                                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                  ).hasMatch(girdi)) {
                                    return AppSettings.t(
                                      'Geçerli bir e-posta adresi girin',
                                      'Enter a valid email address',
                                    );
                                  }
                                } else if (!RegExp(
                                  r'^[a-z0-9_]{3,20}$',
                                ).hasMatch(girdi.toLowerCase())) {
                                  return AppSettings.t(
                                    '3-20 karakter; küçük harf, rakam ve _ kullanın',
                                    '3-20 chars; lowercase letters, digits and _ only',
                                  );
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.person_outline),
                                labelText: AppSettings.t(
                                  'Kullanıcı adı veya E-posta',
                                  'Username or Email',
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _sifre,
                              obscureText: _sifreGizli,
                              validator: (value) {
                                final sifre = value ?? '';
                                if (sifre.isEmpty) {
                                  return AppSettings.t(
                                    'Şifre gerekli',
                                    'Password is required',
                                  );
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.lock_outline),
                                labelText: AppSettings.t('Şifre', 'Password'),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _sifreGizli
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(
                                    () => _sifreGizli = !_sifreGizli,
                                  ),
                                ),
                              ),
                            ),
                            if (_kilitli) ...[
                              const SizedBox(height: 14),
                              AnswerFeedback(
                                isClose: false,
                                message: AppSettings.t(
                                  'Çok fazla hatalı deneme. $_kalanSaniye sn bekleyin.',
                                  'Too many failed attempts. Wait ${_kalanSaniye}s.',
                                ),
                              ),
                            ] else if (_hata != null) ...[
                              const SizedBox(height: 14),
                              AnswerFeedback(isClose: false, message: _hata!),
                            ],
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: (_yukleniyor || _kilitli)
                                  ? null
                                  : _girisYap,
                              child: Text(
                                _kilitli
                                    ? AppSettings.t(
                                        'Bekleyin ($_kalanSaniye sn)',
                                        'Wait (${_kalanSaniye}s)',
                                      )
                                    : AppSettings.t('Giriş Yap', 'Log In'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: (_yukleniyor || _kilitli)
                                  ? null
                                  : _kayitOl,
                              icon: const Icon(Icons.person_add_outlined),
                              label: Text(
                                AppSettings.t('Kayıt Ol', 'Register'),
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextButton.icon(
                              onPressed: (_yukleniyor || _kilitli)
                                  ? null
                                  : _sifremiUnuttum,
                              icon: const Icon(
                                Icons.lock_reset_rounded,
                                size: 18,
                              ),
                              label: Text(
                                AppSettings.t(
                                  'Şifremi Unuttum',
                                  'Forgot Password',
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    AppSettings.t('veya', 'or'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: (_yukleniyor || _kilitli)
                                  ? null
                                  : _googleIleGiris,
                              icon: const Icon(Icons.g_mobiledata, size: 28),
                              label: Text(
                                AppSettings.t(
                                  'Google ile giriş yap',
                                  'Sign in with Google',
                                ),
                              ),
                            ),
                            if (_yukleniyor) ...[
                              const SizedBox(height: 16),
                              const Center(child: CircularProgressIndicator()),
                            ],
                          ],
                        ),
                      ),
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
