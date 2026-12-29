/// Safely parses JSON numeric fields even if a database driver serialized 64-bit ints as strings.
double toDoubleOr(dynamic value, double fallback) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}

/// Safely parses JSON integer fields even if serialized as strings (e.g. Postgres int8 / BIGINT).
int toIntOr(dynamic value, int fallback) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final trimmed = value.trim();
    return int.tryParse(trimmed) ?? num.tryParse(trimmed)?.toInt() ?? fallback;
  }
  return fallback;
}
