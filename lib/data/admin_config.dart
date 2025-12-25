import '../models/admin_profile.dart';
import '../models/student_record.dart';
import '../utils/roll.dart';
import 'roster.dart';

final Map<String, List<List<int>>> _mentorRanges = <String, List<List<int>>>{
  'Mrs.S.R.Saranya AP/AI&DS': <List<int>>[
    <int>[120, 140],
  ],
  'Mr.M.Boobalan AP/AI&DS': <List<int>>[
    <int>[141, 145],
  ],
  'Mrs.I.Suganya AP/AI&DS': <List<int>>[
    <int>[146, 164],
  ],
  'Mrs.A.Aruna AP/AI&DS': <List<int>>[
    <int>[165, 508],
  ],
};

List<List<int>> _flattenRanges(List<List<int>> segments) => segments;

const String _departmentAids = 'AI&DS';
final List<List<int>> _fullDepartmentRollRange = _flattenRanges(<List<int>>[
  <int>[120, 508],
]);

final List<AdminProfile> adminProfiles = <AdminProfile>[
  AdminProfile(
    id: 'mentor-saranya',
    role: 'mentor',
    name: 'Mrs.S.R.Saranya',
    shortTitle: 'Mentor Saranya',
    department: _departmentAids,
    passkey: 'MENTOR-SARANYA',
    handlesRolls: _mentorRanges['Mrs.S.R.Saranya AP/AI&DS'],
  ),
  AdminProfile(
    id: 'mentor-boobalan',
    role: 'mentor',
    name: 'Mr.M.Boobalan',
    shortTitle: 'Mentor Boobalan',
    department: _departmentAids,
    passkey: 'MENTOR-BOOBALAN',
    handlesRolls: _mentorRanges['Mr.M.Boobalan AP/AI&DS'],
  ),
  AdminProfile(
    id: 'mentor-suganya',
    role: 'mentor',
    name: 'Mrs.I.Suganya',
    shortTitle: 'Mentor Suganya',
    department: _departmentAids,
    passkey: 'MENTOR-SUGANYA',
    handlesRolls: _mentorRanges['Mrs.I.Suganya AP/AI&DS'],
  ),
  AdminProfile(
    id: 'mentor-aruna',
    role: 'mentor',
    name: 'Mrs.A.Aruna',
    shortTitle: 'Mentor Aruna',
    department: _departmentAids,
    passkey: 'MENTOR-ARUNA',
    handlesRolls: _mentorRanges['Mrs.A.Aruna AP/AI&DS'],
  ),
  AdminProfile(
    id: 'ca-saranya',
    role: 'ca',
    name: 'Mrs.S.R.Saranya',
    shortTitle: 'Class Advisor',
    department: _departmentAids,
    passkey: 'CA-SARANYA',
    handlesRolls: _fullDepartmentRollRange,
  ),
  AdminProfile(
    id: 'hod-vijayaragavan',
    role: 'hod',
    name: 'Dr.S.Vijayaragavan',
    shortTitle: 'HoD AI&DS',
    department: _departmentAids,
    passkey: 'HOD-AIDS',
    handlesRolls: _fullDepartmentRollRange,
  ),
  AdminProfile(
    id: 'warden-girls',
    role: 'warden',
    name: 'Girls Hostel Warden',
    shortTitle: 'Warden',
    department: 'Hostel',
    passkey: 'WARDEN-GIRLS',
    hostellerOnly: true,
    genderFocus: 'female',
  ),
  AdminProfile(
    id: 'dean-student-affairs',
    role: 'dean',
    name: 'Dean of Student Affairs',
    shortTitle: 'Dean',
    department: 'MEC',
    passkey: 'DEAN-MEC',
  ),
  AdminProfile(
    id: 'principal-mec',
    role: 'principal',
    name: 'Principal MEC',
    shortTitle: 'Principal',
    department: 'MEC',
    passkey: 'PRINCIPAL-MEC',
  ),
  AdminProfile(
    id: 'hostel-manager-men',
    role: 'hostelManager',
    name: 'Hostel Manager',
    shortTitle: 'Hostel Manager',
    department: 'Hostel',
    passkey: 'HOSTEL-MANAGER',
    genderFocus: 'male',
  ),
  AdminProfile(
    id: 'hostel-supervisor',
    role: 'supervisor',
    name: 'Hostel Supervisor',
    shortTitle: 'Supervisor',
    department: 'Hostel',
    passkey: 'SUPERVISOR',
    hostellerOnly: true,
    genderFocus: 'male',
  ),
  AdminProfile(
    id: 'gate-staff',
    role: 'gateStaff',
    name: 'Gate Operations',
    shortTitle: 'Gate Staff',
    department: 'Security',
    passkey: 'GATE-ACCESS',
  ),
];

AdminProfile? findAdminById(String id) {
  try {
    return adminProfiles.firstWhere((profile) => profile.id == id);
  } catch (_) {
    return null;
  }
}

List<AdminProfile> listAdminsByDepartment(String? department) {
  if (department == null) {
    return adminProfiles;
  }
  return adminProfiles.where((profile) => profile.department == department).toList(growable: false);
}

AdminProfile? resolveProfileForRole(
  String role,
  String rollNumber,
  String gender,
  String residence,
) {
  final numeric = RollUtils.extractNumeric(rollNumber);
  try {
    return adminProfiles.firstWhere((profile) {
      if (profile.role != role) return false;
      if (profile.genderFocus != null && profile.genderFocus != gender) return false;
      if (profile.hostellerOnly && residence != 'hosteller') return false;
      if (profile.handlesRolls != null) {
        return RollUtils.isWithinRanges(numeric, profile.handlesRolls!);
      }
      return true;
    });
  } catch (_) {
    return null;
  }
}

List<StudentRecord> studentsForProfile(AdminProfile profile) {
  return classRoster.where((student) {
    final numeric = RollUtils.extractNumeric(student.rollNumber);
    final rangeMatch = profile.handlesRolls != null
        ? RollUtils.isWithinRanges(numeric, profile.handlesRolls!)
        : true;
    final hostellerMatch = profile.hostellerOnly ? student.residence == 'hosteller' : true;
    final genderMatch = profile.genderFocus != null ? student.gender == profile.genderFocus : true;
    return rangeMatch && hostellerMatch && genderMatch;
  }).toList(growable: false);
}
