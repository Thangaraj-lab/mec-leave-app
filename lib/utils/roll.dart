class RollUtils {
  static const basePrefix = '24AD';

  static String normalize(String raw) {
    final trimmed = raw.trim().toUpperCase();
    if (trimmed.startsWith(basePrefix)) {
      return trimmed;
    }
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return '';
    }
    final numeric = int.tryParse(digits);
    if (numeric == null) {
      return '';
    }
    return toRollCode(numeric);
  }

  static String toRollCode(int value) {
    final threeDigits = value.toString().padLeft(3, '0');
    return '$basePrefix$threeDigits';
  }

  static int extractNumeric(String rollCode) {
    final match = RegExp(r'(\d{3})$').firstMatch(rollCode);
    return match != null ? int.tryParse(match.group(1)!) ?? -1 : -1;
  }

  static bool isWithinRanges(int numericRoll, List<List<int>> ranges) {
    if (numericRoll < 0) {
      return false;
    }
    return ranges.any((range) {
      if (range.length < 2) return false;
      final start = range[0];
      final end = range[1];
      return numericRoll >= start && numericRoll <= end;
    });
  }
}
