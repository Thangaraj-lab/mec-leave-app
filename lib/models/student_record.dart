class StudentRecord {
  const StudentRecord({
    required this.rollNumber,
    required this.name,
    required this.department,
    required this.year,
    required this.section,
    required this.gender,
    required this.residence,
    required this.passkey,
    this.photoUrl,
    this.barcodeValue,
  });

  final String rollNumber;
  final String name;
  final String department;
  final String year;
  final String section;
  final String gender;
  final String residence;
  final String passkey;
  final String? photoUrl;
  final String? barcodeValue;
}
