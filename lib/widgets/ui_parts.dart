import 'dart:convert';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class GradientHeader extends StatelessWidget {
  final Widget child;
  final double? height;
  final EdgeInsetsGeometry padding;

  const GradientHeader({
    super.key,
    required this.child,
    this.height,
    this.padding = const EdgeInsets.fromLTRB(24, 28, 24, 54),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [AppTheme.indigoMid, Color(0xFF102447)]
              : const [AppTheme.midnight, AppTheme.indigoMid],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        border: Border(
          bottom: BorderSide(
            color: AppTheme.gold.withValues(alpha: isDark ? 0.80 : 0.85),
            width: 2,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.midnight.withValues(alpha: isDark ? 0.45 : 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -28,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.cyanGlow.withValues(alpha: isDark ? 0.12 : 0.10),
              ),
            ),
          ),
          Positioned(
            left: -20,
            bottom: -34,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.gold.withValues(alpha: isDark ? 0.11 : 0.09),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: card,
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.goldRich.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(icon, color: colorScheme.onPrimaryContainer),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: Theme.of(context).textTheme.headlineMedium),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AnswerFeedback extends StatelessWidget {
  final bool isClose;
  final String message;

  const AnswerFeedback({
    super.key,
    required this.isClose,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isClose ? AppTheme.amber : colorScheme.error;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(isClose ? Icons.tips_and_updates : Icons.cancel, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class UserAvatar extends StatelessWidget {
  final String username;
  final String? photoUrl;
  final double size;
  final bool showRing;
  final VoidCallback? onTap;
  final String? tooltip;

  const UserAvatar({
    super.key,
    required this.username,
    this.photoUrl,
    this.size = 92,
    this.showRing = true,
    this.onTap,
    this.tooltip,
  });

  Widget _buildImage(double innerSize, Widget Function() fallback) {
    final raw = (photoUrl ?? '').trim();
    if (raw.isEmpty) return fallback();

    if (raw.startsWith('data:image')) {
      final commaIdx = raw.indexOf(',');
      if (commaIdx != -1) {
        try {
          final bytes = base64Decode(raw.substring(commaIdx + 1));
          return Image.memory(
            bytes,
            width: innerSize,
            height: innerSize,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => fallback(),
          );
        } catch (_) {
          return fallback();
        }
      }
      return fallback();
    }

    return Image.network(
      raw,
      width: innerSize,
      height: innerSize,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => fallback(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final initial = username.isEmpty ? '?' : username.substring(0, 1).toUpperCase();
    final innerSize = showRing ? size - 8 : size;

    Widget fallback() => Container(
      width: innerSize,
      height: innerSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
          fontSize: size * 0.38,
          color: colorScheme.onPrimaryContainer,
        ),
      ),
    );

    final Widget avatar = showRing
        ? Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(3.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppTheme.gold, AppTheme.cyanGlow],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.gold.withValues(alpha: 0.30),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipOval(child: _buildImage(innerSize, fallback)),
          )
        : SizedBox(
            width: size,
            height: size,
            child: ClipOval(child: _buildImage(innerSize, fallback)),
          );

    if (onTap == null) return avatar;

    final interactive = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: avatar,
      ),
    );

    if (tooltip == null) return interactive;
    return Tooltip(message: tooltip!, child: interactive);
  }
}

class ErrorRetryView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorRetryView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 46,
                  color: AppTheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(AppSettings.t('Tekrar Dene', 'Try Again')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StreakFlameBadge extends StatelessWidget {
  final int streak;
  final VoidCallback? onTap;

  const StreakFlameBadge({
    super.key,
    required this.streak,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = streak > 0;
    final flameColor = active ? const Color(0xFFFF8C24) : AppTheme.gold.withValues(alpha: 0.45);

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.midnightSurface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active
              ? const Color(0xFFFF9F2E)
              : AppTheme.gold.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: const Color(0xFFFF8C24).withValues(alpha: 0.38),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 20,
            color: flameColor,
          ),
          const SizedBox(width: 4),
          Text(
            '$streak',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: active
                  ? AppTheme.headerForeground
                  : AppTheme.headerForeground.withValues(alpha: 0.7),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );

    final tip = AppSettings.t(
      'Günlük Seri: $streak gün',
      'Daily Streak: $streak days',
    );

    if (onTap == null) {
      return Tooltip(message: tip, child: badge);
    }
    return Tooltip(
      message: tip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: badge,
      ),
    );
  }
}
