import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/leave_request.dart';
import '../styles/app_theme.dart';
import '../utils/workflow.dart';

class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.request,
    required this.dateFormatter,
    this.selectedRole,
    this.onApprove,
    this.onReject,
    this.onMarkScanned,
    this.onRecordEntry,
    this.onRecordExit,
    this.footer,
  });

  final LeaveRequest request;
  final DateFormat dateFormatter;
  final String? selectedRole;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onMarkScanned;
  final VoidCallback? onRecordEntry;
  final VoidCallback? onRecordExit;
  final Widget? footer;

  bool get _hasApprovalActions => onApprove != null || onReject != null;
  bool get _hasGateActions =>
      onMarkScanned != null || onRecordEntry != null || onRecordExit != null;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration(),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(request: request, selectedRole: selectedRole),
          const SizedBox(height: 20),
          _InfoGrid(request: request, formatter: dateFormatter),
          const SizedBox(height: 20),
          _FlowStrip(request: request),
          if (_hasApprovalActions || _hasGateActions) ...[
            const SizedBox(height: 20),
            _ActionSection(
              onApprove: onApprove,
              onReject: onReject,
              onMarkScanned: onMarkScanned,
              onRecordEntry: onRecordEntry,
              onRecordExit: onRecordExit,
            ),
          ],
          if (footer != null) ...[
            const SizedBox(height: 24),
            const Divider(color: AppTheme.borderSoft),
            const SizedBox(height: 16),
            footer!,
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.request, required this.selectedRole});

  final LeaveRequest request;
  final String? selectedRole;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                request.studentName,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                request.studentRoll,
                style: const TextStyle(color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.borderSoft),
                color: const Color(0x14000000),
              ),
              child: Text(
                request.department,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (selectedRole != null) ...[
              const SizedBox(height: 8),
              Text(
                'Acting as $selectedRole',
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.request, required this.formatter});

  final LeaveRequest request;
  final DateFormat formatter;

  @override
  Widget build(BuildContext context) {
    final items = <_InfoItem>[
      _InfoItem(label: 'From', value: _formatDate(request.formDate)),
      _InfoItem(label: 'Return', value: _formatDate(request.returnDate)),
      _InfoItem(label: 'Days', value: request.days.toString()),
      _InfoItem(label: 'Reason', value: request.reason),
      _InfoItem(label: 'Address', value: request.address),
      _InfoItem(label: 'Residence', value: request.residence.toUpperCase()),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final hasBoundedWidth =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
        final availableWidth = hasBoundedWidth
            ? constraints.maxWidth
            : screenWidth;
        final width = availableWidth > 0 ? availableWidth : screenWidth;
        final isNarrow = width < 640;
        final twoUpWidth = width - 24;
        final tileWidth = isNarrow
            ? width
            : (twoUpWidth > 0 ? twoUpWidth / 2 : width / 2);

        return SizedBox(
          width: width,
          child: Wrap(
            spacing: 24,
            runSpacing: 16,
            children: items
                .map(
                  (item) => SizedBox(
                    width: tileWidth,
                    child: _InfoTile(item: item),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }

  String _formatDate(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }
    return formatter.format(parsed);
  }
}

class _InfoItem {
  const _InfoItem({required this.label, required this.value});

  final String label;
  final String value;
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.item});

  final _InfoItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xB50A0F1F),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Text(item.value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _FlowStrip extends StatelessWidget {
  const _FlowStrip({required this.request});

  final LeaveRequest request;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: request.flow
          .map(
            (role) => Container(
              width: 180,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xB5020617),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    WorkflowUtils.roleLabels[role] ?? role,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _StatusBadge(status: request.approvalStatus(role)),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final Map<String, Color> colors = <String, Color>{
      'approved': const Color(0xFF34D399),
      'pending': const Color(0xFFFDE047),
      'rejected': const Color(0xFFFB7185),
      'skipped': const Color(0xFF93C5FD),
    };
    final color = colors[status] ?? AppTheme.textMuted;
    final label = status == 'skipped'
        ? 'Not needed'
        : status[0].toUpperCase() + status.substring(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withOpacity(0.15),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _ActionSection extends StatelessWidget {
  const _ActionSection({
    this.onApprove,
    this.onReject,
    this.onMarkScanned,
    this.onRecordEntry,
    this.onRecordExit,
  });

  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onMarkScanned;
  final VoidCallback? onRecordEntry;
  final VoidCallback? onRecordExit;

  @override
  Widget build(BuildContext context) {
    final actionChips = <Widget>[];
    if (onMarkScanned != null) {
      actionChips.add(
        _GhostButton(
          label: 'Mark gate scanned',
          icon: Icons.qr_code_2,
          onPressed: onMarkScanned,
        ),
      );
    }
    if (onRecordEntry != null) {
      actionChips.add(
        _GhostButton(
          label: 'Record entry',
          icon: Icons.login,
          onPressed: onRecordEntry,
        ),
      );
    }
    if (onRecordExit != null) {
      actionChips.add(
        _GhostButton(
          label: 'Record exit',
          icon: Icons.logout,
          onPressed: onRecordExit,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onApprove != null || onReject != null)
          Row(
            children: [
              if (onApprove != null)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(Icons.check),
                    label: const Text('Approve request'),
                  ),
                ),
              if (onApprove != null && onReject != null)
                const SizedBox(width: 12),
              if (onReject != null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                  ),
                ),
            ],
          ),
        if (actionChips.isNotEmpty) ...[
          if (onApprove != null || onReject != null) const SizedBox(height: 12),
          Wrap(spacing: 12, runSpacing: 12, children: actionChips),
        ],
      ],
    );
  }
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
