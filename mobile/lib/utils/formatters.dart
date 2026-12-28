import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppColors {
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFFCCFBF1);
  static const Color secondary = Color(0xFF0284C7);
  static const Color surfaceBg = Color(0xFFF4F7F9);
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
}

class Formatters {
  static const List<String> _bulanShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String rupiah(int amount) {
    final formatted = NumberFormat('#,##0', 'en_US')
        .format(amount)
        .replaceAll(',', '.');
    return 'Rp $formatted';
  }

  static String dateTimeShort(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(raw.replaceAll(' ', 'T'));
    if (parsed == null) return raw;
    final day = parsed.day.toString().padLeft(2, '0');
    final month = _bulanShort[parsed.month - 1];
    final hour = parsed.hour.toString().padLeft(2, '0');
    final minute = parsed.minute.toString().padLeft(2, '0');
    return '$day $month ${parsed.year}, $hour:$minute';
  }

  static String sanitizeServerUrl(String input) {
    var trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'http://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.endsWith('/index.php')) {
      trimmed = trimmed.substring(0, trimmed.length - '/index.php'.length);
    }
    return trimmed;
  }

  static String photoUrl(String baseUrl, String fileName, {String? fallback}) {
    final cleanBase = sanitizeServerUrl(baseUrl);
    if (cleanBase.isEmpty || fileName.trim().isEmpty) {
      return fallback ?? '';
    }
    return '$cleanBase/index.php?action=foto&file=${Uri.encodeComponent(fileName)}';
  }

  static Color statusForeground(String status) {
    switch (status) {
      case 'Dikirim ke Laundry':
        return const Color(0xFFB45309);
      case 'Siap Diambil':
        return const Color(0xFF0369A1);
      case 'Selesai Diambil':
        return const Color(0xFF15803D);
      default:
        return AppColors.textMuted;
    }
  }

  static Color statusBackground(String status) {
    switch (status) {
      case 'Dikirim ke Laundry':
        return const Color(0xFFFEF3C7);
      case 'Siap Diambil':
        return const Color(0xFFE0F2FE);
      case 'Selesai Diambil':
        return const Color(0xFFDCFCE7);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  static IconData statusIcon(String status) {
    switch (status) {
      case 'Dikirim ke Laundry':
        return Icons.local_shipping_outlined;
      case 'Siap Diambil':
        return Icons.inventory_2_outlined;
      case 'Selesai Diambil':
        return Icons.verified_outlined;
      default:
        return Icons.help_outline;
    }
  }
}
