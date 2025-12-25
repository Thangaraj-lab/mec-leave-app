import '../data/roster.dart';
import 'roll.dart';

class PasskeyUtils {
  static final RegExp _pattern = RegExp(r'^\d{4}$');

  static bool isValid(String? value) {
    if (value == null) return false;
    return _pattern.hasMatch(value.trim());
  }

  static String derive(String rollNumber) {
    final rosterRecord = getStudentByRoll(rollNumber);
    final rosterPasskey = rosterRecord?.passkey.trim();
    if (isValid(rosterPasskey)) {
      return rosterPasskey!;
    }

    final normalized = RollUtils.normalize(rollNumber);
    final numeric = RollUtils.extractNumeric(normalized);
    if (numeric >= 0) {
      final hash = (numeric * 7 + numeric * 13 + numeric % 100) % 10000;
      return hash.toString().padLeft(4, '0');
    }

    final source = normalized.isNotEmpty ? normalized : rollNumber;
    var digest = 0;
    for (var index = 0; index < source.length; index += 1) {
      digest += source.codeUnitAt(index) * (index + 17);
    }
    return (digest.abs() % 10000).toString().padLeft(4, '0');
  }

  static String ensure(String rollNumber, String? existing) {
    if (isValid(existing)) {
      return existing!.trim();
    }
    return derive(rollNumber);
  }
}
