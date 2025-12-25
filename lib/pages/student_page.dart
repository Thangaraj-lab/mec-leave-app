
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/leave_request.dart';
import '../services/supabase_service.dart';
import '../styles/app_theme.dart';
import '../utils/roll.dart';
import '../widgets/app_page.dart';
import '../widgets/app_panel.dart';
import '../widgets/request_card.dart';

class StudentPage extends StatefulWidget {
  const StudentPage({super.key});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  final _service = SupabaseService();
  final _rollController = TextEditingController();
  final _dateFormatter = DateFormat('dd MMM, yyyy');

  String _normalizedRoll = '';

  @override
  void dispose() {
    _rollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      children: [
        Text('Students dashboard', style: AppTheme.eyebrowStyle()),
        const SizedBox(height: 4),
        Text(
          'Track approvals and gate logs just like the desktop portal.',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter your roll number', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              _buildSearchBar(),
            ],
          ),
        ),
        const SizedBox(height: 20),
        StreamBuilder<List<LeaveRequest>>(
          stream: _service.streamRequests(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return AppPanel(child: Text('Unable to load requests: ${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final requests = snapshot.data!;
            final filtered = _normalizedRoll.isEmpty
                ? <LeaveRequest>[]
                : requests.where((request) => request.studentRoll == _normalizedRoll).toList();

            if (_normalizedRoll.isEmpty) {
              return AppPanel(
                child: Text(
                  'Enter your roll number above to view submissions and gate logs.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.textMuted),
                ),
              );
            }

            if (filtered.isEmpty) {
              return AppPanel(
                child: Text('No leave forms yet. Submit one from the Apply tab.',
                    style: Theme.of(context).textTheme.bodyLarge),
              );
            }

            final pending = filtered
              .where((request) => request.flow.any((role) => request.approvalStatus(role) == 'pending'))
              .length;
            final cleared = filtered.where((request) => request.isGateReady).length;

            return Column(
              children: [
                _StatsRow(total: filtered.length, pending: pending, cleared: cleared),
                const SizedBox(height: 20),
                ...filtered.map(
                  (request) => Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: _StudentRequestBlock(
                      request: request,
                      formatter: _dateFormatter,
                      entryLabel: request.entryTime == null ? null : _formatTime(request.entryTime!),
                      exitLabel: request.exitTime == null ? null : _formatTime(request.exitTime!),
                      service: _service,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final hasBoundedWidth =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
        final maxWidth = hasBoundedWidth ? constraints.maxWidth : screenWidth;
        final width = maxWidth.isFinite && maxWidth > 0 ? maxWidth : screenWidth;
        final isCompact = width < 460;
        final field = TextField(
          controller: _rollController,
          decoration: const InputDecoration(
            labelText: 'Enter roll number',
            hintText: '24AD146',
          ),
          textCapitalization: TextCapitalization.characters,
        );
        final button = FilledButton(
          onPressed: _applyRoll,
          child: const Text('Load status'),
        );

        final buttonWrapper = SizedBox(height: 48, child: button);

        if (isCompact) {
          return SizedBox(
            width: width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                field,
                const SizedBox(height: 12),
                buttonWrapper,
              ],
            ),
          );
        }

        return SizedBox(
          width: width,
          child: Row(
            children: [
              Expanded(child: field),
              const SizedBox(width: 12),
              Flexible(fit: FlexFit.loose, child: buttonWrapper),
            ],
          ),
        );
      },
    );
  }

  void _applyRoll() {
    final normalized = RollUtils.normalize(_rollController.text);
    setState(() {
      _normalizedRoll = normalized;
    });
  }

  String _formatTime(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }
    return DateFormat('dd MMM, hh:mm a').format(parsed.toLocal());
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.total, required this.pending, required this.cleared});

  final int total;
  final int pending;
  final int cleared;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final hasBoundedWidth =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
        final width = hasBoundedWidth ? constraints.maxWidth : screenWidth;
        final effectiveWidth =
            width.isFinite && width > 0 ? width : screenWidth;
        final isNarrow = effectiveWidth < 640;
        final cards = [
          _MetricCard(label: 'Total requests', value: total.toString()),
          _MetricCard(label: 'Pending approvals', value: pending.toString()),
          _MetricCard(label: 'Cleared & gate ready', value: cleared.toString()),
        ];
        if (isNarrow) {
          return SizedBox(
            width: effectiveWidth,
            child: Column(
              children: cards
                  .map((card) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: card,
                      ))
                  .toList(),
            ),
          );
        }
        return SizedBox(
          width: effectiveWidth,
          child: Row(
            children: [
              for (final entry in cards.asMap().entries) ...[
                Expanded(child: entry.value),
                if (entry.key != cards.length - 1) const SizedBox(width: 16),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: 3, color: AppTheme.textMuted)),
          const SizedBox(height: 8),
          Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _StudentRequestBlock extends StatefulWidget {
  const _StudentRequestBlock({
    required this.request,
    required this.formatter,
    required this.entryLabel,
    required this.exitLabel,
    required this.service,
  });

  final LeaveRequest request;
  final DateFormat formatter;
  final String? entryLabel;
  final String? exitLabel;
  final SupabaseService service;

  @override
  State<_StudentRequestBlock> createState() => _StudentRequestBlockState();
}

class _StudentRequestBlockState extends State<_StudentRequestBlock> {
  bool _recordingEntry = false;
  bool _recordingExit = false;
  String? _statusMessage;
  String? _errorMessage;

  @override
  void didUpdateWidget(covariant _StudentRequestBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed = oldWidget.request.id != widget.request.id ||
        oldWidget.request.gateQrScanned != widget.request.gateQrScanned ||
        oldWidget.request.entryTime != widget.request.entryTime ||
        oldWidget.request.exitTime != widget.request.exitTime;
    if (changed) {
      setState(() {
        _statusMessage = null;
        _errorMessage = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    return RequestCard(
      request: request,
      dateFormatter: widget.formatter,
      footer: request.isGateReady
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PasskeyTile(passkey: request.passkey ?? 'N/A'),
                const SizedBox(height: 16),
                _buildGateSection(context),
                const SizedBox(height: 16),
                _MovementLog(entryLabel: widget.entryLabel, exitLabel: widget.exitLabel),
              ],
            )
          : const _PendingHint(),
    );
  }

  Widget _buildGateSection(BuildContext context) {
    final gateUnlocked = widget.request.gateQrScanned;
    final entryDisabled = !gateUnlocked || widget.request.entryTime != null || _recordingEntry;
    final exitDisabled = !gateUnlocked || widget.request.exitTime != null || _recordingExit;

    final children = <Widget>[];

    if (!gateUnlocked) {
      children.add(_buildLockedBanner());
      children.add(const SizedBox(height: 12));
      children.add(const Text(
        'Security scans the barcode on your MEC ID (or validates the 4-digit passkey) from their console. As soon as they unlock it, the controls below go live.',
        style: TextStyle(color: AppTheme.textMuted),
      ));
    } else {
      children.add(_buildUnlockedBanner());
      children.add(const SizedBox(height: 12));
      children.add(
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: entryDisabled ? null : _recordEntry,
                child: _recordingEntry
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.request.entryTime == null ? 'Record entry' : 'Entry recorded'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: exitDisabled ? null : _recordExit,
                child: _recordingExit
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.request.exitTime == null ? 'Record exit' : 'Exit recorded'),
              ),
            ),
          ],
        ),
      );
    }

    if (_statusMessage != null) {
      children
        ..add(const SizedBox(height: 12))
        ..add(_StatusText(message: _statusMessage!, success: true));
    }
    if (_errorMessage != null) {
      children
        ..add(const SizedBox(height: 12))
        ..add(_StatusText(message: _errorMessage!, success: false));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildLockedBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x33F8FAFC)),
        color: const Color(0x190F172A),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text('Waiting for gate verification', style: TextStyle(fontWeight: FontWeight.w600)),
          SizedBox(height: 6),
          Text(
            'Show this passkey to the guard only if the barcode scan fails. They will unlock entry/exit from their console.',
            style: TextStyle(color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildUnlockedBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.4)),
        color: const Color(0x1422C55E),
      ),
      child: const Text(
        'Gate verified. Use these buttons exactly when you enter or exit. Each action locks after recording.',
        style: TextStyle(color: Color(0xFF22C55E), fontWeight: FontWeight.w600),
      ),
    );
  }

  Future<void> _recordEntry() async {
    if (_recordingEntry || widget.request.entryTime != null) {
      return;
    }
    setState(() {
      _recordingEntry = true;
      _statusMessage = null;
      _errorMessage = null;
    });
    try {
      await widget.service.recordEntry(widget.request);
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Entry recorded successfully.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Entry could not be recorded. Try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _recordingEntry = false);
      }
    }
  }

  Future<void> _recordExit() async {
    if (_recordingExit || widget.request.exitTime != null) {
      return;
    }
    setState(() {
      _recordingExit = true;
      _statusMessage = null;
      _errorMessage = null;
    });
    try {
      await widget.service.recordExit(widget.request);
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Exit recorded successfully.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Exit could not be recorded. Try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _recordingExit = false);
      }
    }
  }
}

class _PasskeyTile extends StatelessWidget {
  const _PasskeyTile({required this.passkey});

  final String passkey;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSoft),
        color: const Color(0xFF050B18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Gate passkey', style: TextStyle(fontSize: 12, letterSpacing: 2, color: AppTheme.textMuted)),
          const SizedBox(height: 10),
          Text(passkey, style: const TextStyle(fontSize: 20, letterSpacing: 6, fontFeatures: [FontFeature.tabularFigures()])),
        ],
      ),
    );
  }
}

class _StatusText extends StatelessWidget {
  const _StatusText({required this.message, required this.success});

  final String message;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? const Color(0xFF34D399) : const Color(0xFFF87171);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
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

class _MovementLog extends StatelessWidget {
  const _MovementLog({required this.entryLabel, required this.exitLabel});

  final String? entryLabel;
  final String? exitLabel;

  @override
  Widget build(BuildContext context) {
    if (entryLabel == null && exitLabel == null) {
      return const Text(
        'No gate movements recorded yet. Gate staff will update the log once you check in/out.',
        style: TextStyle(color: AppTheme.textMuted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Movement log', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (entryLabel != null)
          Text('Entry: $entryLabel', style: const TextStyle(color: AppTheme.textMuted)),
        if (exitLabel != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Exit: $exitLabel', style: const TextStyle(color: AppTheme.textMuted)),
          ),
      ],
    );
  }
}

class _PendingHint extends StatelessWidget {
  const _PendingHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSoft),
        color: const Color(0x150E1628),
      ),
      child: const Text(
        'This request is still moving through approvals. Gate passkey will appear once everyone clears it.',
        style: TextStyle(color: AppTheme.textMuted),
      ),
    );
  }
}

