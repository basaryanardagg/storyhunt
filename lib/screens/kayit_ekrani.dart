import 'dart:async';
import 'package:flutter/material.dart';

import '../models/kullanici.dart';
import '../services/depo.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';
import 'ana_menu.dart';

class KayitEkrani extends StatefulWidget {
  final Depo depo;
  final bool dogrulamaModu;
  final String? baslangicEposta;

  const KayitEkrani({
    super.key,
    required this.depo,
    this.dogrulamaModu = false,
    this.baslangicEposta,
  });

  @override
  State<KayitEkrani> createState() => _KayitEkraniState();
}

class _KayitEkraniState extends State<KayitEkrani> {
  final _formKey = GlobalKey<FormState>();
  final _nick = TextEditingController();
  final _eposta = TextEditingController();
  final _sifre = TextEditingController();
  final _sifreTekrar = TextEditingController();

  bool _sifreGizli = true;
  bool _sifreTekrarGizli = true;
  bool _yukleniyor = false;
  bool _dogrulamaBekleniyor = false;
  String? _hata;
  String _gonderilenEposta = '';
  Kullanici? _kayitliKullanici;
  int _tekrarGonderKalan = 0;
  Timer? _sayacTimer;

  static final _nickDesen = RegExp(r'^[a-z0-9_]{3,20}$');
  static final _epostaDesen = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    _dogrulamaBekleniyor = widget.dogrulamaModu;
    _gonderilenEposta = widget.baslangicEposta ?? '';
  }

  @override
  void dispose() {
    _sayacTimer?.cancel();
    _nick.dispose();
    _eposta.dispose();
    _sifre.dispose();
    _sifreTekrar.dispose();
    super.dispose();
  }

  void _sayaciBaslat() {
    _sayacTimer?.cancel();
    setState(() => _tekrarGonderKalan = 60);
    _sayacTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_tekrarGonderKalan <= 1) {
        timer.cancel();
        setState(() => _tekrarGonderKalan = 0);
      } else {
        setState(() => _tekrarGonderKalan--);
      }
    });
  }

  Future<void> _kayitOl() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _hata = null;
      _yukleniyor = true;
    });

    try {
      final k = await widget.depo.kayitOl(
        _nick.text.trim().toLowerCase(),
        _sifre.text,
        eposta: _eposta.text.trim().toLowerCase(),
      );
      if (!mounted) return;
      setState(() {
        _kayitliKullanici = k;
        _gonderilenEposta = _eposta.text.trim().toLowerCase();
        _dogrulamaBekleniyor = true;
        _yukleniyor = false;
      });
      _sayaciBaslat();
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
          'Kayıt sırasında bir hata oluştu.',
          'An error occurred during registration.',
        );
        _yukleniyor = false;
      });
    }
  }

  Future<void> _dogrulamayiKontrolEt() async {
    setState(() {
      _hata = null;
      _yukleniyor = true;
    });
    try {
      final dogrulandi = await widget.depo.epostaDogrulandiMi();
      if (!mounted) return;
      if (!dogrulandi) {
        setState(() => _yukleniyor = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppSettings.t(
                'E-posta henüz doğrulanmadı. Gelen kutusu ve spam klasöründeki bağlantıya tıklayın.',
                'Email is not verified yet. Please click the link in your inbox or spam folder.',
              ),
            ),
          ),
        );
        return;
      }

      final kullanici =
          _kayitliKullanici ?? await widget.depo.oturumuGetir();
      if (!mounted) return;
      if (kullanici == null) {
        setState(() {
          _yukleniyor = false;
          _hata = AppSettings.t(
            'Kullanıcı profili alınamadı. Lütfen giriş yapın.',
            'Could not load profile. Please log in.',
          );
        });
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => AnaMenu(depo: widget.depo, kullanici: kullanici),
        ),
        (_) => false,
      );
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
          'Doğrulama kontrol edilemedi.',
          'Could not check verification status.',
        );
        _yukleniyor = false;
      });
    }
  }

  Future<void> _tekrarGonder() async {
    if (_tekrarGonderKalan > 0) return;
    setState(() {
      _hata = null;
      _yukleniyor = true;
    });
    try {
      await widget.depo.dogrulamaEpostasiGonder();
      if (!mounted) return;
      setState(() => _yukleniyor = false);
      _sayaciBaslat();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Doğrulama e-postası tekrar gönderildi.',
              'Verification email resent.',
            ),
          ),
        ),
      );
    } on DepoHatasi catch (e) {
      if (!mounted) return;
      setState(() {
        _hata = e.mesaj;
        _yukleniyor = false;
      });
    }
  }

  Future<void> _giriseDon() async {
    await widget.depo.cikisYap();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Widget _dogrulamaIcerigi(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.goldRich.withValues(alpha: 0.6),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.mark_email_read_rounded,
                size: 36,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppSettings.t('E-postanı Doğrula', 'Verify Your Email'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            _gonderilenEposta.isNotEmpty
                ? AppSettings.t(
                    '$_gonderilenEposta adresine doğrulama bağlantısı gönderdik. Hesabını güvenle aktif etmek için e-postandaki bağlantıya tıkla (spam/gereksiz klasörünü de kontrol et).',
                    'We sent a verification link to $_gonderilenEposta. Click the link in your email to activate your account (check spam/junk folder too).',
                  )
                : AppSettings.t(
                    'E-posta adresine doğrulama bağlantısı gönderdik. Hesabını aktif etmek için e-postandaki bağlantıya tıkla.',
                    'We sent a verification link to your email address. Click the link to activate your account.',
                  ),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (_hata != null) ...[
            const SizedBox(height: 14),
            AnswerFeedback(isClose: false, message: _hata!),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _yukleniyor ? null : _dogrulamayiKontrolEt,
            icon: _yukleniyor
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.verified_user_rounded),
            label: Text(
              AppSettings.t('Doğruladım, Devam Et', 'I Verified, Continue'),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: (_yukleniyor || _tekrarGonderKalan > 0)
                ? null
                : _tekrarGonder,
            icon: const Icon(Icons.send_rounded),
            label: Text(
              _tekrarGonderKalan > 0
                  ? AppSettings.t(
                      'Tekrar Gönder ($_tekrarGonderKalan sn)',
                      'Resend (${_tekrarGonderKalan}s)',
                    )
                  : AppSettings.t('Doğrulamayı Tekrar Gönder', 'Resend Email'),
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _yukleniyor ? null : _giriseDon,
            child: Text(
              AppSettings.t('Giriş Ekranına Dön', 'Back to Login'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kayitFormu(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nick,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final ad = (value ?? '').trim().toLowerCase();
                if (ad.isEmpty) {
                  return AppSettings.t(
                    'Kullanıcı adı (nick) gerekli',
                    'Username is required',
                  );
                }
                if (!_nickDesen.hasMatch(ad)) {
                  return AppSettings.t(
                    '3-20 karakter; yalnızca küçük harf, rakam ve _ kullanın',
                    '3-20 chars; lowercase letters, digits and _ only',
                  );
                }
                return null;
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.person_outline),
                labelText: AppSettings.t('Kullanıcı adı (Nick)', 'Username'),
                helperText: AppSettings.t(
                  'Küçük harf, rakam ve _ (3-20 karakter)',
                  'Lowercase letters, digits and _ (3-20 chars)',
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _eposta,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final ep = (value ?? '').trim();
                if (ep.isEmpty) {
                  return AppSettings.t(
                    'E-posta adresi gerekli',
                    'Email address is required',
                  );
                }
                if (!_epostaDesen.hasMatch(ep)) {
                  return AppSettings.t(
                    'Geçerli bir e-posta adresi girin (Gmail, Hotmail vb.)',
                    'Enter a valid email address (Gmail, Hotmail, etc.)',
                  );
                }
                return null;
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.email_outlined),
                labelText: AppSettings.t('E-posta', 'Email'),
                hintText: 'ornek@gmail.com',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _sifre,
              obscureText: _sifreGizli,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final s = value ?? '';
                if (s.isEmpty) {
                  return AppSettings.t('Şifre gerekli', 'Password is required');
                }
                if (s.length < 6) {
                  return AppSettings.t(
                    'Şifre en az 6 karakter olmalı',
                    'Password must be at least 6 characters',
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
                  onPressed: () => setState(() => _sifreGizli = !_sifreGizli),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _sifreTekrar,
              obscureText: _sifreTekrarGizli,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _kayitOl(),
              validator: (value) {
                if ((value ?? '') != _sifre.text) {
                  return AppSettings.t(
                    'Şifreler eşleşmiyor',
                    'Passwords do not match',
                  );
                }
                return null;
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.lock_reset_outlined),
                labelText: AppSettings.t('Şifre Tekrar', 'Confirm Password'),
                suffixIcon: IconButton(
                  icon: Icon(
                    _sifreTekrarGizli
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _sifreTekrarGizli = !_sifreTekrarGizli),
                ),
              ),
            ),
            if (_hata != null) ...[
              const SizedBox(height: 14),
              AnswerFeedback(isClose: false, message: _hata!),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _yukleniyor ? null : _kayitOl,
              icon: _yukleniyor
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.person_add_rounded),
              label: Text(
                AppSettings.t(
                  'Kayıt Ol ve Doğrulama Gönder',
                  'Register & Send Verification',
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _yukleniyor ? null : () => Navigator.of(context).pop(),
              child: Text(
                AppSettings.t(
                  'Zaten hesabın var mı? Giriş Yap',
                  'Already have an account? Log In',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _dogrulamaBekleniyor
              ? AppSettings.t('E-posta Doğrulama', 'Email Verification')
              : AppSettings.t('Kayıt Ol', 'Register'),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GradientHeader(
                    padding: const EdgeInsets.fromLTRB(24, 22, 24, 48),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipOval(
                            child: Image.asset(
                              'assets/images/storyhunt_logo.png',
                              width: 82,
                              height: 82,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _dogrulamaBekleniyor
                                ? AppSettings.t(
                                    'Hesap Güvenliği',
                                    'Account Security',
                                  )
                                : AppSettings.t(
                                    'StoryHunt\'a Katıl',
                                    'Join StoryHunt',
                                  ),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: AppTheme.headerForeground),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -28),
                    child: _dogrulamaBekleniyor
                        ? _dogrulamaIcerigi(context)
                        : _kayitFormu(context),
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
