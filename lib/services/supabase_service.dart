import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/leave_request.dart';
import '../utils/passkey.dart';

class SupabaseService {
  SupabaseClient get _client => Supabase.instance.client;
  static const _table = 'leave_requests';
  static final Set<String> _repairedPasskeys = <String>{};

  static const approvalSequence = <String>[
    'mentor',
    'ca',
    'hod',
    'warden',
    'dean',
    'principal',
    'hostelManager',
    'supervisor',
    'gateStaff',
  ];

  static List<String> deriveFlow(String gender, String residence) {
    final path = <String>['mentor', 'ca', 'hod'];
    if (gender == 'female') {
      path.addAll(['warden', 'principal']);
    } else {
      path.add('hostelManager');
    }
    return path;
  }

  static Map<String, String> buildApprovalState(List<String> flow) {
    return {
      for (final role in approvalSequence)
        role: flow.contains(role) ? 'pending' : 'skipped',
    };
  }

  Stream<List<LeaveRequest>> streamRequests() {
    return _client
        .from(_table)
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) {
          return rows.map((row) {
            final request = LeaveRequest.fromSupabase(row);
            if (_needsPasskey(request)) {
              final enriched = _attachPasskey(request);
              _queuePasskeyRepair(enriched);
              return enriched;
            }
            return request;
          }).toList();
        });
  }

  Future<void> createRequest(LeaveRequestDraft draft) async {
    final flow = deriveFlow(draft.gender, draft.residence);
    final approvals = buildApprovalState(flow);
    final days = _computeDuration(draft.formDate, draft.returnDate);
    final now = DateTime.now().toUtc();

    final request = LeaveRequest(
      id: const Uuid().v4(),
      studentName: draft.studentName,
      studentRoll: draft.studentRoll,
      studentPhone: draft.studentPhone,
      parentPhone: draft.parentPhone,
      department: draft.department,
      year: draft.year,
      section: draft.section,
      formDate: draft.formDate,
      returnDate: draft.returnDate,
      days: days,
      reason: draft.reason,
      address: draft.address,
      gender: draft.gender,
      residence: draft.residence,
      approvals: approvals,
      flow: flow,
      createdAt: now,
    );

    await _client.from(_table).insert(request.toSupabaseRow());
  }

  Future<void> updateApproval({
    required LeaveRequest request,
    required String role,
    required String status,
  }) async {
    if (!_canRoleAct(request, role)) {
      return;
    }
    final updatedApprovals = Map<String, dynamic>.from(request.approvals);
    updatedApprovals[role] = status;

    var updated = request.copyWith(approvals: updatedApprovals);
    if (_needsPasskey(updated)) {
      updated = _attachPasskey(updated);
    }

    await _client.from(_table).upsert(updated.toSupabaseRow());
  }

  Future<void> markGateScan(LeaveRequest request) async {
    final updated = request.copyWith(gateQrScanned: true);
    await _client.from(_table).upsert(updated.toSupabaseRow());
  }

  Future<void> recordEntry(LeaveRequest request) async {
    final stamp = DateTime.now().toUtc().toIso8601String();
    final updated = request.copyWith(entryTime: stamp);
    await _client.from(_table).upsert(updated.toSupabaseRow());
    await _sendMovementSms(updated, 'entry', stamp);
  }

  Future<void> recordExit(LeaveRequest request) async {
    final stamp = DateTime.now().toUtc().toIso8601String();
    final updated = request.copyWith(exitTime: stamp, consumed: true);
    await _client.from(_table).upsert(updated.toSupabaseRow());
    await _sendMovementSms(updated, 'exit', stamp);
  }

  int _computeDuration(String from, String to) {
    try {
      final fromDate = DateTime.parse(from);
      final toDate = DateTime.parse(to);
      final diff = toDate.difference(fromDate).inDays + 1;
      return diff <= 0 ? 1 : diff;
    } catch (_) {
      return 1;
    }
  }

  bool _canRoleAct(LeaveRequest request, String role) {
    final index = request.flow.indexOf(role);
    if (index == -1) {
      return false;
    }
    if (index == 0) {
      return true;
    }
    for (final prevRole in request.flow.take(index)) {
      if (request.approvalStatus(prevRole) != 'approved') {
        return false;
      }
    }
    return true;
  }

  Future<void> _sendMovementSms(LeaveRequest request, String marker, String timestamp) async {
    final contacts = {
      request.studentPhone.trim(),
      request.parentPhone.trim(),
    }..removeWhere((phone) => phone.isEmpty);

    if (contacts.isEmpty) {
      return;
    }

    final payload = {
      'movement': marker,
      'studentName': request.studentName,
      'studentRoll': request.studentRoll,
      'timestamp': timestamp,
      'phones': contacts.toList(),
    };

    try {
      await _client.functions.invoke('send-sms', body: payload);
    } catch (error) {
      debugPrint('SMS notification failed: $error');
    }
  }

  static bool _needsPasskey(LeaveRequest request) {
    return request.isGateReady && !PasskeyUtils.isValid(request.passkey);
  }

  LeaveRequest _attachPasskey(LeaveRequest request) {
    final ensured = PasskeyUtils.ensure(request.studentRoll, request.passkey);
    if (ensured == request.passkey) {
      return request;
    }
    return request.copyWith(passkey: ensured);
  }

  void _queuePasskeyRepair(LeaveRequest request) {
    if (!_repairedPasskeys.add(request.id)) {
      return;
    }
    unawaited(_persistPasskey(request));
  }

  Future<void> _persistPasskey(LeaveRequest request) async {
    try {
      await _client.from(_table).upsert(request.toSupabaseRow());
    } catch (error) {
      _repairedPasskeys.remove(request.id);
      debugPrint('Failed to persist passkey for ${request.id}: $error');
    }
  }
}
