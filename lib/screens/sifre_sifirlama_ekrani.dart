import 'dart:async';
import 'package:flutter/material.dart';

import '../services/depo.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_parts.dart';

class SifreSifirlamaEkrani extends StatefulWidget {
  final Depo depo;
  final String? baslangicEposta;

  const SifreSifirlamaEkrani({
    super.key,
    required this.depo,
    this.baslangicEposta,
  });

  @override
  State<SifreSifirlamaEkrani> createState() => _SifreSifirlamaEkraniState();
}

class _SifreSifirlamaEkraniState extends State<SifreSifirlamaEkrani> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _eposta;
  bool _yukleniyor = false;
  bool _gonderildi = false;
  String? _hata;
  int _tekrarGonderKalan = 0;
  Timer? _sayacTimer;

  static final _epostaDesen = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    _eposta = TextEditingController(text: widget.baslangicEposta ?? '');
  }

  @override
  void dispose() {
    _sayacTimer?.cancel();
    _eposta.dispose();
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

  Future<void> _gonder() async {
    if (!_gonderildi && !(_formKey.currentState?.validate() ?? false)) return;
    if (_tekrarGonderKalan > 0) return;

    setState(() {
      _hata = null;
      _yukleniyor = true;
    });

    try {
      await widget.depo.sifreSifirlamaGonder(_eposta.text);
      if (!mounted) return;
      setState(() {
        _gonderildi = true;
        _yukleniyor = false;
      });
      _sayaciBaslat();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.t(
              'Şifre sıfırlama bağlantısı e-posta adresine gönderildi.',
              'Password reset link sent to your email.',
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
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hata = AppSettings.t(
          'Bağlantı gönderilirken bir hata oluştu.',
          'An error occurred while sending the reset link.',
        );
        _yukleniyor = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppSettings.t('Şifremi Unuttum', 'Forgot Password')),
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
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              color: AppTheme.gold.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.gold.withValues(alpha: 0.8),
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.lock_reset_rounded,
                              size: 40,
                              color: AppTheme.gold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppSettings.t(
                              'Şifre Sıfırlama',
                              'Reset Password',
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
                    child: AppCard(
                      padding: const EdgeInsets.all(24),
                      child: _gonderildi
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: colorScheme.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.mark_email_read_rounded,
                                      size: 34,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  AppSettings.t(
                                    'E-postanı Kontrol Et',
                                    'Check Your Email',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  AppSettings.t(
                                    '${_eposta.text.trim()} adresine şifre sıfırlama bağlantısı gönderdik. Gelen kutunu ve spam/gereksiz klasörünü kontrol et.',
                                    'We sent a password reset link to ${_eposta.text.trim()}. Please check your inbox and spam folder.',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                if (_hata != null) ...[
                                  const SizedBox(height: 14),
                                  AnswerFeedback(
                                    isClose: false,
                                    message: _hata!,
                                  ),
                                ],
                                const SizedBox(height: 20),
                                FilledButton.icon(
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: const Icon(Icons.login_rounded),
                                  label: Text(
                                    AppSettings.t(
                                      'Giriş Ekranına Dön',
                                      'Back to Login',
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed:
                                      (_yukleniyor || _tekrarGonderKalan > 0)
                                      ? null
                                      : _gonder,
                                  icon: const Icon(Icons.send_rounded),
                                  label: Text(
                                    _tekrarGonderKalan > 0
                                        ? AppSettings.t(
                                            'Tekrar Gönder ($_tekrarGonderKalan sn)',
                                            'Resend (${_tekrarGonderKalan}s)',
                                          )
                                        : AppSettings.t(
                                            'Bağlantıyı Tekrar Gönder',
                                            'Resend Reset Link',
                                          ),
                                  ),
                                ),
                              ],
                            )
                          : Form(
                              key: _formKey,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    AppSettings.t(
                                      'Hesabına kayıtlı e-posta adresini gir. Firebase üzerinden şifre sıfırlama bağlantısı göndereceğiz.',
                                      'Enter the email address registered to your account. We will send a password reset link via Firebase.',
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  ),
                                  const SizedBox(height: 18),
                                  TextFormField(
                                    controller: _eposta,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _gonder(),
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
                                          'Geçerli bir e-posta adresi girin',
                                          'Enter a valid email address',
                                        );
                                      }
                                      return null;
                                    },
                                    decoration: InputDecoration(
                                      prefixIcon: const Icon(
                                        Icons.email_outlined,
                                      ),
                                      labelText: AppSettings.t(
                                        'E-posta',
                                        'Email',
                                      ),
                                      hintText: 'ornek@gmail.com',
                                    ),
                                  ),
                                  if (_hata != null) ...[
                                    const SizedBox(height: 14),
                                    AnswerFeedback(
                                      isClose: false,
                                      message: _hata!,
                                    ),
                                  ],
                                  const SizedBox(height: 20),
                                  FilledButton.icon(
                                    onPressed: _yukleniyor ? null : _gonder,
                                    icon: _yukleniyor
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.send_rounded),
                                    label: Text(
                                      AppSettings.t(
                                        'Sıfırlama Bağlantısı Gönder',
                                        'Send Reset Link',
                                      ),
                                    ),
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
        ),
      ),
    );
  }
}
