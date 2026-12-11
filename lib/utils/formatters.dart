/// Petites fonctions de formatage, sans dépendance externe.
library;

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Affiche une valeur numérique sans décimale inutile (`25.0` -> `25`).
String formatNumber(double value, {int decimals = 1}) {
  if (value.isNaN || value.isInfinite) return '—';
  final fixed = value.toStringAsFixed(decimals);
  if (fixed.contains('.')) {
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }
  return fixed;
}

/// Affiche une valeur statistique avec une décimale stable.
String formatStatValue(double value) {
  if (value.isNaN || value.isInfinite) return '—';
  return value.toStringAsFixed(1);
}

String formatClock(DateTime date) {
  final local = date.toLocal();
  return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

String formatShortDay(DateTime date) {
  final local = date.toLocal();
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// `Aujourd'hui, 10:30`, `Hier, 18:05` ou `08/12/2026 14:20`.
String formatDateTime(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));

  if (_sameDay(local, now)) {
    return "Aujourd'hui, ${formatClock(local)}";
  }
  if (_sameDay(local, yesterday)) {
    return 'Hier, ${formatClock(local)}';
  }
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year} '
      '${formatClock(local)}';
}

/// Version courte pour les listes de mesures.
String formatMeasurementTime(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));

  if (_sameDay(local, now)) return 'Aujourd’hui · ${formatClock(local)}';
  if (_sameDay(local, yesterday)) return 'Hier · ${formatClock(local)}';
  return '${formatShortDay(local)} · ${formatClock(local)}';
}

/// Libellé de jour utilisé pour regrouper les mesures.
String formatDayLabel(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));

  if (_sameDay(local, now)) return 'Aujourd’hui';
  if (_sameDay(local, yesterday)) return 'Hier';
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year}';
}

/// `À l'instant`, `Il y a 5 min`, `Il y a 2 h`, `Il y a 3 j`.
String formatRelative(DateTime? date) {
  if (date == null) return 'Jamais';

  final difference = DateTime.now().difference(date.toLocal());
  if (difference.isNegative || difference.inSeconds < 45) {
    return "À l'instant";
  }
  if (difference.inMinutes < 60) {
    return 'Il y a ${difference.inMinutes} min';
  }
  if (difference.inHours < 24) {
    return 'Il y a ${difference.inHours} h';
  }
  if (difference.inDays < 7) {
    return 'Il y a ${difference.inDays} j';
  }
  return formatShortDay(date);
}
