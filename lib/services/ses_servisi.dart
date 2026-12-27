import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

class SesServisi {
  SesServisi._();

  static final AudioPlayer _player = AudioPlayer();

  static Future<void> _cal(String assetYolu) async {
    if (!AppSettings.isSoundEnabled) return;
    try {
      await _player.stop();
      await _player.play(AssetSource(assetYolu));
    } catch (_) {
      // Test veya ses desteklemeyen ortamlarda sessizce devam et
    }
  }

  static Future<void> dogruCal() async {
    if (AppSettings.isHapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    await _cal('sounds/dogru.wav');
  }

  static Future<void> yanlisCal() async {
    if (AppSettings.isHapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
    await _cal('sounds/yanlis.wav');
  }

  static Future<void> ipucuCal() async {
    if (AppSettings.isHapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    await _cal('sounds/ipucu.wav');
  }

  static void tikla() {
    if (AppSettings.isHapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }
}
