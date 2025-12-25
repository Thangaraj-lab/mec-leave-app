import 'dart:convert';

import 'package:uuid/uuid.dart';

class LeaveRequest {
  LeaveRequest({
    required this.id,
    required this.studentName,
    required this.studentRoll,
    required this.studentPhone,
    required this.parentPhone,
    required this.department,
    required this.year,
    required this.section,
    required this.formDate,
    required this.returnDate,
    required this.days,
    required this.reason,
    required this.address,
    required this.gender,
    required this.residence,
    required this.approvals,
    required this.flow,
    required this.createdAt,
    this.passkey,
    this.gateQrScanned = false,
    this.entryTime,
    this.exitTime,
    this.consumed = false,
  });

  final String id;
  final String studentName;
  final String studentRoll;
  final String studentPhone;
  final String parentPhone;
  final String department;
  final String year;
  final String section;
  final String formDate;
  final String returnDate;
  final int days;
  final String reason;
  final String address;
  final String gender;
  final String residence;
  final Map<String, dynamic> approvals;
  final List<String> flow;
  final DateTime createdAt;
  final String? passkey;
  final bool gateQrScanned;
  final String? entryTime;
  final String? exitTime;
  final bool consumed;

  factory LeaveRequest.empty() {
    final now = DateTime.now().toUtc();
    return LeaveRequest(
      id: const Uuid().v4(),
      studentName: '',
      studentRoll: '',
      studentPhone: '',
      parentPhone: '',
      department: '',
      year: '',
      section: '',
      formDate: now.toIso8601String(),
      returnDate: now.toIso8601String(),
      days: 1,
      reason: '',
      address: '',
      gender: 'male',
      residence: 'hosteller',
      approvals: const {},
      flow: const [],
      createdAt: now,
    );
  }

  factory LeaveRequest.fromSupabase(Map<String, dynamic> row) {
    final request = Map<String, dynamic>.from(row['request'] as Map? ?? {});
    final approvals = Map<String, dynamic>.from(request['approvals'] as Map? ?? {});
    final flow = List<String>.from((request['flow'] as List?)?.cast<String>() ?? []);

    return LeaveRequest(
      id: row['id'] as String? ?? request['id'] as String? ?? const Uuid().v4(),
      studentName: request['studentName'] as String? ?? 'Unknown',
      studentRoll: request['studentRoll'] as String? ?? 'Unknown',
      studentPhone: request['studentPhone'] as String? ?? '',
      parentPhone: request['parentPhone'] as String? ?? '',
      department: request['department'] as String? ?? '-',
      year: request['year'] as String? ?? '-',
      section: request['section'] as String? ?? '-',
      formDate: request['formDate'] as String? ?? '',
      returnDate: request['returnDate'] as String? ?? '',
      days: request['days'] as int? ?? 1,
      reason: request['reason'] as String? ?? '-',
      address: request['address'] as String? ?? '-',
      gender: request['gender'] as String? ?? 'male',
      residence: request['residence'] as String? ?? 'hosteller',
      approvals: approvals,
      flow: flow,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.now().toUtc(),
      passkey: request['passkey'] as String?,
      gateQrScanned: request['gateQrScanned'] as bool? ?? false,
      entryTime: request['entryTime'] as String?,
      exitTime: request['exitTime'] as String?,
      consumed: request['consumed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'studentName': studentName,
      'studentRoll': studentRoll,
      'studentPhone': studentPhone,
      'parentPhone': parentPhone,
      'department': department,
      'year': year,
      'section': section,
      'formDate': formDate,
      'returnDate': returnDate,
      'days': days,
      'reason': reason,
      'address': address,
      'gender': gender,
      'residence': residence,
      'approvals': approvals,
      'flow': flow,
      'passkey': passkey,
      'gateQrScanned': gateQrScanned,
      'entryTime': entryTime,
      'exitTime': exitTime,
      'consumed': consumed,
      'createdAt': createdAt.toIso8601String(),
    }..removeWhere((_, value) => value == null);
  }

  Map<String, dynamic> toSupabaseRow() {
    return {
      'id': id,
      'request': jsonDecode(jsonEncode(toJson())),
      'created_at': createdAt.toIso8601String(),
    };
  }

  LeaveRequest copyWith({
    String? id,
    String? studentName,
    String? studentRoll,
    String? studentPhone,
    String? parentPhone,
    String? department,
    String? year,
    String? section,
    String? formDate,
    String? returnDate,
    int? days,
    String? reason,
    String? address,
    String? gender,
    String? residence,
    Map<String, dynamic>? approvals,
    List<String>? flow,
    DateTime? createdAt,
    String? passkey,
    bool? gateQrScanned,
    String? entryTime,
    String? exitTime,
    bool? consumed,
  }) {
    return LeaveRequest(
      id: id ?? this.id,
      studentName: studentName ?? this.studentName,
      studentRoll: studentRoll ?? this.studentRoll,
      studentPhone: studentPhone ?? this.studentPhone,
      parentPhone: parentPhone ?? this.parentPhone,
      department: department ?? this.department,
      year: year ?? this.year,
      section: section ?? this.section,
      formDate: formDate ?? this.formDate,
      returnDate: returnDate ?? this.returnDate,
      days: days ?? this.days,
      reason: reason ?? this.reason,
      address: address ?? this.address,
      gender: gender ?? this.gender,
      residence: residence ?? this.residence,
      approvals: approvals ?? Map<String, dynamic>.from(this.approvals),
      flow: flow ?? List<String>.from(this.flow),
      createdAt: createdAt ?? this.createdAt,
      passkey: passkey ?? this.passkey,
      gateQrScanned: gateQrScanned ?? this.gateQrScanned,
      entryTime: entryTime ?? this.entryTime,
      exitTime: exitTime ?? this.exitTime,
      consumed: consumed ?? this.consumed,
    );
  }

  String approvalStatus(String role) {
    return approvals[role] as String? ?? 'skipped';
  }

  bool get isFullyApproved {
    if (flow.isEmpty) {
      return false;
    }
    for (final role in flow) {
      if (approvalStatus(role) != 'approved') {
        return false;
      }
    }
    return true;
  }

  bool get isGateReady {
    if (flow.isEmpty) {
      return false;
    }
    final releaseRole = gender == 'male' ? 'hostelManager' : 'principal';
    final releaseIndex = flow.indexOf(releaseRole);
    final checkpoint = releaseIndex >= 0 ? releaseIndex + 1 : flow.length;
    if (checkpoint == 0) {
      return false;
    }
    for (final role in flow.take(checkpoint)) {
      if (approvalStatus(role) != 'approved') {
        return false;
      }
    }
    return true;
  }
}

class LeaveRequestDraft {
  LeaveRequestDraft({
    required this.studentName,
    required this.studentRoll,
    required this.studentPhone,
    required this.parentPhone,
    required this.department,
    required this.year,
    required this.section,
    required this.formDate,
    required this.returnDate,
    required this.reason,
    required this.address,
    required this.gender,
    required this.residence,
  });

  final String studentName;
  final String studentRoll;
  final String studentPhone;
  final String parentPhone;
  final String department;
  final String year;
  final String section;
  final String formDate;
  final String returnDate;
  final String reason;
  final String address;
  final String gender;
  final String residence;
}
