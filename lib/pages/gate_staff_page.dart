import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/roster.dart';
import '../models/leave_request.dart';
import '../models/student_record.dart';
import '../services/supabase_service.dart';
import '../styles/app_theme.dart';
import '../utils/gate_constants.dart';
import '../utils/roll.dart';
import '../widgets/app_page.dart';
import '../widgets/app_panel.dart';

class GateStaffPage extends StatefulWidget {
  const GateStaffPage({super.key});

  @override
  State<GateStaffPage> createState() => _GateStaffPageState();
}

class _GateStaffPageState extends State<GateStaffPage> {
  final _service = SupabaseService();
  final _rollController = TextEditingController();
  final _passkeyController = TextEditingController();
  late final MobileScannerController _scannerController;

  String? _activeRequestId;
  String _selectedDepartment = 'ALL';
  String? _statusMessage;
  bool _statusSuccess = false;
  Timer? _statusTimer;
  bool _scannerActive = false;
  bool _processingScan = false;
  String? _scannerNotice;
  String? _scannerError;
  Timer? _scannerTimer;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
  }

  @override
  void dispose() {
    _scannerController.dispose();
    _rollController.dispose();
    _passkeyController.dispose();
    _statusTimer?.cancel();
    _scannerTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<LeaveRequest>>(
      stream: _service.streamRequests(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage(
            children: [
              Text('Security console', style: AppTheme.eyebrowStyle()),
              const SizedBox(height: 12),
              AppPanel(
                child: Text('Unable to load requests: ${snapshot.error}'),
              ),
            ],
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final requests = snapshot.data!;
        final activeRequest = _activeRequestId == null
            ? null
            : _findById(requests, _activeRequestId!);
        if (_activeRequestId != null && activeRequest == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _activeRequestId = null);
          });
        }

        final activeStudent =
          activeRequest == null ? null : getStudentByRoll(activeRequest.studentRoll);

        final logRequests = requests
            .where((req) => req.entryTime != null || req.exitTime != null)
            .toList();
        final departmentBuckets = _buildDepartmentBuckets(logRequests);
        final summaries = departmentBuckets.entries
            .map(
              (entry) =>
                  _DepartmentSummary(department: entry.key, count: entry.value),
            )
            .toList();
        _validateDepartmentSelection(summaries);

        final filteredLogs = _selectedDepartment == 'ALL'
            ? logRequests
            : logRequests
                  .where((req) => _departmentFor(req) == _selectedDepartment)
                  .toList();

        return AppPage(
          children: [
            Text('Security console', style: AppTheme.eyebrowStyle()),
            const SizedBox(height: 6),
            Text(
              'Gate staff · Manage QR scans, passkeys, and entry/exit logs.',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            AppPanel(child: _buildQrSection()),
            const SizedBox(height: 20),
            AppPanel(child: _buildBarcodeSection(requests)),
            const SizedBox(height: 20),
            AppPanel(child: _buildPasskeySection(requests)),
            if (activeRequest != null) ...[
              const SizedBox(height: 20),
              AppPanel(
                child: _ActiveRequestPanel(
                  request: activeRequest,
                  student: activeStudent,
                  onClear: () => setState(() => _activeRequestId = null),
                  onRecordEntry: () => _recordEntry(activeRequest),
                  onRecordExit: () => _recordExit(activeRequest),
                ),
              ),
            ],
            if (summaries.isNotEmpty) ...[
              const SizedBox(height: 20),
              AppPanel(
                child: _buildDepartmentPanel(summaries, logRequests.length),
              ),
            ],
            const SizedBox(height: 20),
            AppPanel(child: _buildLogsSection(filteredLogs)),
          ],
        );
      },
    );
  }

  Widget _buildQrSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Gate QR code — students scan this',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderSoft),
            color: const Color(0xFF050A18),
          ),
          child: Column(
            children: [
              QrImageView(
                data: gateQrCode,
                size: 220,
                gapless: true,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.white,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                gateQrCode,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.accentPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBarcodeSection(List<LeaveRequest> requests) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Scan student ID barcode',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        const Text(
          'Hold the PVC card inside the frame. The scanner locks once the barcode payload (24AD###) is detected.',
          style: TextStyle(color: AppTheme.textMuted),
        ),
        const SizedBox(height: 16),
        if (_scannerNotice != null)
          _StatusBanner(message: _scannerNotice!, success: true),
        if (_scannerError != null)
          _StatusBanner(message: _scannerError!, success: false),
        FilledButton.icon(
          onPressed: _processingScan ? null : _toggleScanner,
          icon: Icon(_scannerActive ? Icons.stop_circle_outlined : Icons.qr_code_scanner),
          label: Text(_scannerActive ? 'Stop scanner' : 'Start scanner'),
        ),
        if (_scannerActive)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: MobileScanner(
                      controller: _scannerController,
                      onDetect: (capture) => _handleBarcodeCapture(capture, requests),
                    ),
                  ),
                  if (_processingScan)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          'Tip: You can also point the tablet camera at a barcode displayed on another phone for quick testing.',
          style: TextStyle(color: AppTheme.textMuted),
        ),
      ],
    );
  }

  Widget _buildPasskeySection(List<LeaveRequest> requests) {
    return LayoutBuilder(
      builder: (context, constraints) {
      final screenWidth = MediaQuery.sizeOf(context).width;
      final hasBoundedWidth =
        constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
      final maxWidth = hasBoundedWidth ? constraints.maxWidth : screenWidth;
      final width = maxWidth.isFinite && maxWidth > 0 ? maxWidth : screenWidth;
      final isCompact = width < 520;

        Widget buildRollField({required bool expand}) {
          final field = TextField(
            controller: _rollController,
            decoration: const InputDecoration(
              labelText: 'Roll number',
              hintText: '24AD146',
            ),
            textCapitalization: TextCapitalization.characters,
          );
          return expand ? Expanded(child: field) : field;
        }

        Widget buildPasskeyField({required bool expand}) {
          final field = TextField(
            controller: _passkeyController,
            decoration: const InputDecoration(labelText: '4-digit passkey'),
            keyboardType: TextInputType.number,
            inputFormatters: [
              LengthLimitingTextInputFormatter(4),
              FilteringTextInputFormatter.digitsOnly,
            ],
          );
          return expand ? Expanded(child: field) : field;
        }

        Widget buildVerifyButton({required bool fullWidth}) {
          final button = FilledButton(
            onPressed: () => _handlePasskeyVerify(requests),
            child: const Text('Verify'),
          );
          if (fullWidth) {
            return SizedBox(width: double.infinity, child: button);
          }
          return Flexible(
            fit: FlexFit.loose,
            child: SizedBox(height: 48, child: button),
          );
        }

        Widget inputs;
        if (isCompact) {
          inputs = Column(
            children: [
              buildRollField(expand: false),
              const SizedBox(height: 12),
              buildPasskeyField(expand: false),
              const SizedBox(height: 12),
              buildVerifyButton(fullWidth: true),
            ],
          );
        } else {
          inputs = SizedBox(
            width: width,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                buildRollField(expand: true),
                const SizedBox(width: 12),
                buildPasskeyField(expand: true),
                const SizedBox(width: 12),
                buildVerifyButton(fullWidth: false),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Passkey fallback',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'When students cannot scan the QR, validate their passkey to unlock gate actions.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            if (_statusMessage != null)
              _StatusBanner(message: _statusMessage!, success: _statusSuccess),
            inputs,
          ],
        );
      },
    );
  }

  Widget _buildDepartmentPanel(
    List<_DepartmentSummary> summaries,
    int totalLogs,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Department log buckets',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Focus on a specific group to review their movement logs.',
          style: TextStyle(color: AppTheme.textMuted),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ChoiceChip(
              label: Text('All (${totalLogs.toString()})'),
              selected: _selectedDepartment == 'ALL',
              onSelected: (_) => setState(() => _selectedDepartment = 'ALL'),
            ),
            ...summaries.map(
              (summary) => ChoiceChip(
                label: Text('${summary.department} (${summary.count})'),
                selected: _selectedDepartment == summary.department,
                onSelected: (_) =>
                    setState(() => _selectedDepartment = summary.department),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLogsSection(List<LeaveRequest> logs) {
    if (logs.isEmpty) {
      return const Text(
        'No entry or exit records yet.',
        style: TextStyle(color: AppTheme.textMuted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Entry / exit logs',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        ...logs.map(
          (request) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderSoft),
                color: const Color(0x15070B15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.studentName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Roll: ${request.studentRoll}',
                              style: const TextStyle(color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${request.department} · ${request.year} ${request.section}',
                        style: const TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (request.entryTime != null)
                    _LogLine(
                      label: 'Entry',
                      value: _formatTimestamp(request.entryTime!),
                    ),
                  if (request.exitTime != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: _LogLine(
                        label: 'Exit',
                        value: _formatTimestamp(request.exitTime!),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Reason: ${request.reason}',
                    style: const TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _toggleScanner() {
    if (_scannerActive) {
      _stopScanner();
      return;
    }
    _scannerController.start();
    setState(() {
      _scannerActive = true;
      _scannerNotice = null;
      _scannerError = null;
    });
  }

  void _handleBarcodeCapture(BarcodeCapture capture, List<LeaveRequest> requests) {
    if (!_scannerActive || _processingScan) {
      return;
    }
    final payload = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim() ?? '')
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    if (payload.isEmpty) {
      return;
    }
    setState(() => _processingScan = true);
    _processBarcodePayload(payload, requests);
  }

  Future<void> _processBarcodePayload(String payload, List<LeaveRequest> requests) async {
    final student = getStudentByBarcode(payload);
    if (student == null) {
      _setScannerFeedback(error: 'Unrecognized barcode. Try again.');
      return;
    }

    final matching = _findRequest(
      requests,
      (request) =>
          request.studentRoll == student.rollNumber && request.isGateReady && !request.consumed,
    );

    if (matching == null) {
      _setScannerFeedback(error: 'No gate-ready leave found for ${student.rollNumber}.');
      return;
    }

    await _service.markGateScan(matching);
    if (!mounted) return;
    _stopScanner();
    FocusScope.of(context).unfocus();
    setState(() => _activeRequestId = matching.id);
    _setScannerFeedback(success: 'Verified ${student.name}. Gate controls unlocked.');
  }

  void _stopScanner() {
    _scannerController.stop();
    setState(() {
      _scannerActive = false;
      _processingScan = false;
    });
  }

  void _setScannerFeedback({String? success, String? error}) {
    _scannerTimer?.cancel();
    setState(() {
      _scannerNotice = success;
      _scannerError = error;
      if (error != null) {
        _processingScan = false;
      }
    });
    if (success != null) {
      _scannerTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() => _scannerNotice = null);
        }
      });
    }
  }

  Future<void> _handlePasskeyVerify(List<LeaveRequest> requests) async {
    final roll = RollUtils.normalize(_rollController.text);
    final passkey = _passkeyController.text.trim();

    if (roll.isEmpty || passkey.isEmpty) {
      _showStatus('Enter roll number and passkey.');
      return;
    }

    final student = getStudentByRoll(roll);
    if (student == null) {
      _showStatus('Student not found for $roll.');
      return;
    }
    if (student.passkey != passkey) {
      _showStatus('Invalid passkey for ${student.rollNumber}.');
      return;
    }

    final matching = _findRequest(requests, (request) {
      final hasPasskey = (request.passkey ?? '').isNotEmpty;
      return request.studentRoll == student.rollNumber &&
          hasPasskey &&
          !request.consumed;
    });

    if (matching == null) {
      _showStatus('No approved leave available for ${student.rollNumber}.');
      return;
    }

    await _service.markGateScan(matching);
    if (!mounted) return;
    _stopScanner();

    FocusScope.of(context).unfocus();
    setState(() {
      _activeRequestId = matching.id;
      _rollController.clear();
      _passkeyController.clear();
    });
    _showStatus(
      'Verified ${student.name}. Gate controls unlocked.',
      success: true,
    );
  }

  Future<void> _recordEntry(LeaveRequest request) async {
    await _service.recordEntry(request);
    if (!mounted) return;
    _showStatus('Entry recorded successfully.', success: true);
  }

  Future<void> _recordExit(LeaveRequest request) async {
    await _service.recordExit(request);
    if (!mounted) return;
    _showStatus('Exit recorded successfully.', success: true);
  }

  void _showStatus(String message, {bool success = false}) {
    _statusTimer?.cancel();
    setState(() {
      _statusMessage = message;
      _statusSuccess = success;
    });
    _statusTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _statusMessage = null);
      }
    });
  }

  Map<String, int> _buildDepartmentBuckets(List<LeaveRequest> logs) {
    if (logs.isEmpty) {
      return const {};
    }
    final buckets = <String, int>{};
    for (final request in logs) {
      final department = _departmentFor(request);
      buckets[department] = (buckets[department] ?? 0) + 1;
    }
    return buckets;
  }

  void _validateDepartmentSelection(List<_DepartmentSummary> summaries) {
    if (_selectedDepartment == 'ALL') return;
    final exists = summaries.any(
      (summary) => summary.department == _selectedDepartment,
    );
    if (!exists) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _selectedDepartment = 'ALL');
      });
    }
  }

  String _departmentFor(LeaveRequest request) {
    final department = request.department.trim();
    return department.isEmpty ? 'AI & DS' : department;
  }

  LeaveRequest? _findById(List<LeaveRequest> source, String id) {
    for (final request in source) {
      if (request.id == id) return request;
    }
    return null;
  }

  LeaveRequest? _findRequest(
    List<LeaveRequest> source,
    bool Function(LeaveRequest request) test,
  ) {
    for (final request in source) {
      if (test(request)) return request;
    }
    return null;
  }

  String _formatTimestamp(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }
    return '${parsed.toLocal()}'.replaceFirst('T', ' ').split('.').first;
  }
}

class _DepartmentSummary {
  const _DepartmentSummary({required this.department, required this.count});

  final String department;
  final int count;
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.message, required this.success});

  final String message;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? const Color(0xFF22C55E) : const Color(0xFFF87171);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4)),
        color: color.withOpacity(0.12),
      ),
      child: Text(
        message,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _LogLine extends StatelessWidget {
  const _LogLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final color = label == 'Entry'
        ? AppTheme.accentPrimary
        : AppTheme.accentSecondary;
    return Row(
      children: [
        Text(
          '$label:',
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(value, style: const TextStyle(color: AppTheme.textMuted)),
        ),
      ],
    );
  }
}

class _ActiveRequestPanel extends StatelessWidget {
  const _ActiveRequestPanel({
    required this.request,
    this.student,
    required this.onClear,
    required this.onRecordEntry,
    required this.onRecordExit,
  });

  final LeaveRequest request;
  final StudentRecord? student;
  final VoidCallback onClear;
  final VoidCallback onRecordEntry;
  final VoidCallback onRecordExit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
      final screenWidth = MediaQuery.sizeOf(context).width;
      final hasBoundedWidth =
        constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
      final maxWidth = hasBoundedWidth ? constraints.maxWidth : screenWidth;
      final width = maxWidth.isFinite && maxWidth > 0 ? maxWidth : screenWidth;
      final isCompact = width < 560;
      final stackActions = width < 420;
        final photoWidget = student?.photoUrl != null ? _StudentPhoto(photoPath: student!.photoUrl!) : null;

        final infoBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              request.studentName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text('${request.studentRoll} · ${request.department}', style: const TextStyle(color: AppTheme.textMuted)),
            Text('${request.year} ${request.section}', style: const TextStyle(color: AppTheme.textMuted)),
          ],
        );

        final clearButton = OutlinedButton(onPressed: onClear, child: const Text('Clear'));

        Widget header;
        if (isCompact) {
          header = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (photoWidget != null) ...[
                Center(child: photoWidget),
                const SizedBox(height: 12),
              ],
              infoBlock,
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerLeft, child: clearButton),
            ],
          );
        } else {
          header = SizedBox(
            width: width,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (photoWidget != null) ...[
                  photoWidget,
                  const SizedBox(width: 16),
                ],
                Expanded(child: infoBlock),
                const SizedBox(width: 16),
                clearButton,
              ],
            ),
          );
        }

        Widget actionButtons;
        if (stackActions) {
          actionButtons = Column(
            children: [
              FilledButton(
                onPressed: request.entryTime == null ? onRecordEntry : null,
                child: Text(request.entryTime == null ? 'Record entry' : 'Entry captured'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: request.exitTime == null ? onRecordExit : null,
                child: Text(request.exitTime == null ? 'Record exit' : 'Exit captured'),
              ),
            ],
          );
        } else {
          actionButtons = SizedBox(
            width: width,
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: request.entryTime == null ? onRecordEntry : null,
                    child: Text(request.entryTime == null ? 'Record entry' : 'Entry captured'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: request.exitTime == null ? onRecordExit : null,
                    child: Text(request.exitTime == null ? 'Record exit' : 'Exit captured'),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            const SizedBox(height: 16),
            const Text(
              'Capture gate movement once you have verified the passkey.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            actionButtons,
            const SizedBox(height: 12),
            if (request.entryTime != null)
              Text('Entry: ${_format(request.entryTime!)}', style: const TextStyle(color: AppTheme.textMuted)),
            if (request.exitTime != null)
              Text('Exit: ${_format(request.exitTime!)}', style: const TextStyle(color: AppTheme.textMuted)),
          ],
        );
      },
    );
  }

  static String _format(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return '${parsed.toLocal()}'.replaceFirst('T', ' ').split('.').first;
  }
}

class _StudentPhoto extends StatelessWidget {
  const _StudentPhoto({required this.photoPath});

  final String photoPath;

  @override
  Widget build(BuildContext context) {
    final isAsset = photoPath.startsWith('assets/');
    final borderRadius = BorderRadius.circular(28);
    final image = isAsset
        ? Image.asset(
            photoPath,
            fit: BoxFit.cover,
            width: 220,
            height: 220,
            errorBuilder: (_, __, ___) => const _PhotoFallback(),
          )
        : Image.network(
            photoPath,
            fit: BoxFit.cover,
            width: 220,
            height: 220,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                width: 220,
                height: 220,
                color: const Color(0x110F172A),
                child: Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded / 
                          loadingProgress.expectedTotalBytes!
                        : null,
                  ),
                ),
              );
            },
            errorBuilder: (_, __, ___) => const _PhotoFallback(),
          );

    return Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x668C9EFF), width: 3),
        borderRadius: borderRadius,
        boxShadow: const [
          BoxShadow(color: Color(0x330F172A), blurRadius: 24, offset: Offset(0, 18)),
        ],
      ),
      child: ClipRRect(borderRadius: borderRadius, child: image),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 220,
      color: const Color(0x110F172A),
      child: const Center(
        child: Icon(Icons.photo, size: 64, color: AppTheme.textMuted),
      ),
    );
  }
}
