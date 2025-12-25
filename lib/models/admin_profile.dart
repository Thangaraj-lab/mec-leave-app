class AdminProfile {
  const AdminProfile({
    required this.id,
    required this.role,
    required this.name,
    required this.shortTitle,
    required this.department,
    required this.passkey,
    this.handlesRolls,
    this.hostellerOnly = false,
    this.genderFocus,
  });

  final String id;
  final String role;
  final String name;
  final String shortTitle;
  final String department;
  final String passkey;
  final List<List<int>>? handlesRolls;
  final bool hostellerOnly;
  final String? genderFocus;
}
