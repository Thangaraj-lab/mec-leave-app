import '../models/student_record.dart';
import '../utils/roll.dart';

List<int> _buildRange(int start, int end) {
  return List<int>.generate(end - start + 1, (index) => start + index);
}

const int _rollStart = 120;
const int _rollEnd = 508;
const String _photoBaseUrl =
  'https://yitkzkudzoyiiypaaebu.supabase.co/storage/v1/object/pub/idcards';

final List<int> _primaryRolls = _buildRange(_rollStart, _rollEnd);

const List<String> _givenNames = <String>[
  'Aarav',
  'Diya',
  'Ishaan',
  'Meera',
  'Rohan',
  'Sahana',
  'Vikram',
  'Tanvi',
  'Neel',
  'Anaya',
  'Arjun',
  'Ira',
];

const List<String> _familyNames = <String>[
  'Subramanian',
  'Krishnan',
  'Narayanan',
  'Reddy',
  'Nair',
  'Patel',
  'Raman',
  'Iyer',
  'Sharma',
  'Menon',
  'Varma',
  'Shetty',
];

const Map<int, String> _genderOverrides = <int, String>{
  120: 'female',
  121: 'female',
  122: 'male',
  123: 'male',
  124: 'male',
  125: 'female',
  126: 'male',
  127: 'male',
  128: 'male',
  129: 'male',
  130: 'male',
  131: 'male',
  132: 'female',
  133: 'male',
  134: 'male',
  135: 'male',
  136: 'male',
  137: 'male',
  138: 'male',
  139: 'female',
  140: 'male',
  141: 'male',
  142: 'female',
  143: 'male',
  144: 'female',
  145: 'female',
  146: 'male',
  147: 'female',
  148: 'male',
  149: 'male',
  150: 'male',
  151: 'female',
  152: 'female',
  153: 'female',
  154: 'male',
  155: 'female',
  156: 'female',
  157: 'male',
  158: 'male',
  159: 'female',
  160: 'male',
  161: 'female',
  162: 'male',
  163: 'male',
  164: 'male',
  165: 'male',
  166: 'male',
  167: 'male',
  168: 'male',
  169: 'male',
  170: 'male',
  171: 'female',
  172: 'male',
  174: 'male',
  501: 'male',
  504: 'female',
  506: 'male',
};

const Map<int, String> _nameOverrides = <int, String>{
  120: 'K. POONGUZHALI',
  121: 'N. PRABHAVATHY',
  122: 'PRATHIP M',
  123: 'M. PRAVEEN',
  124: 'P. PRAVEEN',
  125: 'P.L. PREETHA',
  126: 'S. RAHUL',
  127: 'S. RAM PRASATH',
  128: 'R. RAMAKRISHNAN',
  129: 'RAMANA V',
  130: 'S. RANJITHKUMAR',
  131: 'L. ROHITH',
  132: 'P. RUBIKA DEVI',
  133: 'R. SAKTHI ELAYAPPAN',
  134: 'K. SAKTHI',
  135: 'SAKTHIVEL K',
  136: 'M. SANJAI',
  137: 'SANJAI S',
  138: 'V. SANJAY',
  139: 'SANMATHI S',
  140: 'S. SARAN',
  141: 'J. SARATHI VARMA',
  142: 'S. SASITHA',
  143: 'S. SATHISH',
  144: 'A. SENCIYA',
  145: 'M. SHAMPREETHA',
  146: 'W. SHANJAY',
  147: 'R. SHANMATHI',
  148: 'SILAMBARASAN C',
  149: 'SIRANJEEVE SR',
  150: 'SIVASAKTHI S',
  151: 'SOWBARANIKA J',
  152: 'P. SREE SASMITHA',
  153: 'J. SRI DHARSHINI',
  154: 'SRIKANTH S',
  155: 'V. SRINITHI',
  156: 'SRINIVETHITHA R',
  157: 'S. SRIVISHNU',
  158: 'SUGHAN P.V.',
  159: 'S. SUJITHA',
  160: 'J. SURIYAPRAKASH',
  161: 'P. SURUTHI',
  162: 'TAMILSELVAN S',
  163: 'THANGARAJ T',
  164: 'THARUN T',
  165: 'R. VENKATAVARATHAN',
  166: 'VEYASHUN P',
  167: 'K. VIGNESHKUMAR',
  168: 'VIGNESHWARAN B',
  169: 'R. VIGNESHWARAN',
  170: 'VIJANTHAR M.C.',
  171: 'K. VIJAYAVANI',
  172: 'V. VIMALRAJ',
  174: 'M. SANJAI',
  501: 'B.P. ASHAWANTH',
  504: 'B. KOWSHIKA',
  506: 'P. PAVISH',
};

const Map<int, String> _residenceOverrides = <int, String>{
  120: 'hosteller',
  121: 'hosteller',
  123: 'dayscholar',
  124: 'dayscholar',
  125: 'dayscholar',
  126: 'dayscholar',
  127: 'dayscholar',
  128: 'dayscholar',
  130: 'dayscholar',
  131: 'hosteller',
  132: 'hosteller',
  133: 'dayscholar',
  134: 'dayscholar',
  136: 'dayscholar',
  138: 'dayscholar',
  140: 'hosteller',
  141: 'dayscholar',
  142: 'dayscholar',
  143: 'dayscholar',
  144: 'dayscholar',
  145: 'hosteller',
  146: 'hosteller',
  147: 'dayscholar',
  152: 'dayscholar',
  153: 'dayscholar',
  155: 'dayscholar',
  157: 'dayscholar',
  159: 'dayscholar',
  160: 'hosteller',
  161: 'hosteller',
  165: 'hosteller',
  167: 'hosteller',
  169: 'dayscholar',
  171: 'dayscholar',
  172: 'dayscholar',
  174: 'dayscholar',
  501: 'hosteller',
  504: 'dayscholar',
  506: 'dayscholar',
};

const Map<int, String> _photoOverrides = <int, String>{
  160: 'SURYA.jpeg',
  163: 'RAJ.jpeg',
};

const Map<int, String> _barcodeOverrides = <int, String>{
  160: '24AD160',
  163: '24AD163',
};

String _buildStudentName(int roll) {
  final offset = roll - _rollStart;
  final first = _givenNames[offset % _givenNames.length];
  final family = _familyNames[(offset ~/ _givenNames.length) % _familyNames.length];
  return '$first $family';
}

String _computePasskey(int roll) {
  final hash = (roll * 7 + roll * 13 + roll % 100) % 10000;
  return hash.toString().padLeft(4, '0');
}

String _resolveGender(int roll) {
  return _genderOverrides[roll] ?? (roll % 2 == 0 ? 'male' : 'female');
}

String _resolveResidence(int roll) {
  final override = _residenceOverrides[roll];
  if (override != null) {
    return override;
  }
  return roll <= 190 || roll >= 450 ? 'hosteller' : 'dayscholar';
}

String? _resolvePhoto(int roll) {
  final file = _photoOverrides[roll];
  if (file == null) {
    return null;
  }
  return '$_photoBaseUrl/$file';
}

String _resolveBarcode(int roll) {
  return _barcodeOverrides[roll] ?? RollUtils.toRollCode(roll);
}

final List<StudentRecord> classRoster = _primaryRolls
    .map(
      (roll) => StudentRecord(
        rollNumber: RollUtils.toRollCode(roll),
        name: _nameOverrides[roll] ?? _buildStudentName(roll),
        department: 'AI & DS',
        year: '2nd Year',
        section: 'C',
        gender: _resolveGender(roll),
        residence: _resolveResidence(roll),
        passkey: _computePasskey(roll),
        photoUrl: _resolvePhoto(roll),
        barcodeValue: _resolveBarcode(roll),
      ),
    )
    .toList(growable: false);

StudentRecord? getStudentByRoll(String rollNumber) {
  final normalized = RollUtils.normalize(rollNumber);
  if (normalized.isEmpty) {
    return null;
  }
  try {
    return classRoster.firstWhere((student) => student.rollNumber == normalized);
  } catch (_) {
    return null;
  }
}

StudentRecord? getStudentByBarcode(String payload) {
  final normalized = RollUtils.normalize(payload);
  if (normalized.isNotEmpty) {
    final match = getStudentByRoll(normalized);
    if (match != null) {
      return match;
    }
  }
  final raw = payload.trim().toUpperCase();
  if (raw.isEmpty) {
    return null;
  }
  try {
    return classRoster.firstWhere(
      (student) => (student.barcodeValue ?? '').toUpperCase() == raw,
    );
  } catch (_) {
    return null;
  }
}

List<String> getRosterRollNumbers() {
  return classRoster.map((student) => student.rollNumber).toList(growable: false);
}
