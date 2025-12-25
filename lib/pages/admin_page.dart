import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/admin_config.dart';
import '../models/admin_profile.dart';
import '../models/leave_request.dart';
import '../models/student_record.dart';
import '../services/supabase_service.dart';
import '../styles/app_theme.dart';
import '../utils/workflow.dart';
import '../widgets/app_page.dart';
import '../widgets/app_panel.dart';
import '../widgets/request_card.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final _service = SupabaseService();
  final _passkey = TextEditingController();
  final _dateFormatter = DateFormat('dd MMM, yyyy');

  String? _selectedDepartment;
  String? _selectedAdminId;
  AdminProfile? _activeProfile;
  String _activeView = 'pending';
  String? _loginError;

  List<String> get _departments =>
      adminProfiles.map((profile) => profile.department).toSet().toList();

  @override
  void dispose() {
    _passkey.dispose();
    super.dispose();
  }

  Future<void> _showDepartmentPicker(BuildContext context) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: _departments
            .map(
              (dept) => ListTile(
                title: Text(dept),
                selected: dept == _selectedDepartment,
                onTap: () => Navigator.pop(context, dept),
              ),
            )
            .toList(),
      ),
    );
    if (selected != null && selected != _selectedDepartment) {
      setState(() {
        _selectedDepartment = selected;
        _selectedAdminId = null;
      });
    }
  }

  Future<void> _showAdminPicker(BuildContext context, List<AdminProfile> profiles) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: profiles
            .map(
              (profile) => ListTile(
                title: Text(profile.shortTitle),
                subtitle: Text(profile.name),
                selected: profile.id == _selectedAdminId,
                onTap: () => Navigator.pop(context, profile.id),
              ),
            )
            .toList(),
      ),
    );
    if (selected != null) {
      setState(() => _selectedAdminId = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    _selectedDepartment ??=
        _departments.isNotEmpty ? _departments.first : null;
    return _activeProfile == null ? _buildLoginView() : _buildDashboard();
  }

  Widget _buildLoginView() {
    final filteredProfiles = listAdminsByDepartment(_selectedDepartment);
    return AppPage(
      children: [
        Text('Admin console', style: AppTheme.eyebrowStyle()),
        const SizedBox(height: 6),
        Text(
          'Choose your mapped department and authenticate with the passkey.',
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: AppPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: () => _showDepartmentPicker(context),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Department',
                      suffixIcon: Icon(Icons.arrow_drop_down),
                    ),
                    child: Text(
                      _selectedDepartment ?? '',
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: filteredProfiles.isEmpty ? null : () => _showAdminPicker(context, filteredProfiles),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Admin profile',
                      suffixIcon: Icon(Icons.arrow_drop_down),
                    ),
                    child: Text(
                      _selectedAdminId != null
                          ? filteredProfiles.firstWhere((p) => p.id == _selectedAdminId).shortTitle
                          : 'Select your role',
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: _selectedAdminId == null
                          ? TextStyle(color: Theme.of(context).hintColor)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passkey,
                  decoration: const InputDecoration(labelText: 'Passkey'),
                  obscureText: true,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _attemptLogin,
                    child: const Text('Enter dashboard'),
                  ),
                ),
                if (_loginError != null) ...[
                  const SizedBox(height: 12),
                  _StatusBanner(message: _loginError!, isError: true),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDashboard() {
    return StreamBuilder<List<LeaveRequest>>(
      stream: _service.streamRequests(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage(
            children: [
              Text('Admin console', style: AppTheme.eyebrowStyle()),
              const SizedBox(height: 12),
              AppPanel(
                child: Text('Failed to load requests: ${snapshot.error}'),
              ),
            ],
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final requests = snapshot.data!;
        final assignedStudents = studentsForProfile(_activeProfile!);
        final studentRolls =
            assignedStudents.map((student) => student.rollNumber).toSet();
        final relevantRequests = requests
            .where((request) => request.flow.contains(_activeProfile!.role) &&
                (studentRolls.isEmpty ||
                    studentRolls.contains(request.studentRoll)))
            .toList();

        final pending = relevantRequests
          .where((request) {
            final status = request.approvalStatus(_activeProfile!.role);
            return status == 'pending' &&
              _isRoleUnlocked(request, _activeProfile!.role);
          })
          .toList();
        final approved = relevantRequests
            .where((request) =>
                request.approvalStatus(_activeProfile!.role) == 'approved')
            .toList();
        final rejected = relevantRequests
            .where((request) =>
                request.approvalStatus(_activeProfile!.role) == 'rejected')
            .toList();
        final notApplied = assignedStudents
            .where((student) =>
                !requests
                    .any((request) => request.studentRoll == student.rollNumber))
            .toList();

        final viewButtons = <_ViewButton>[
          _ViewButton(key: 'pending', label: 'Pending', count: pending.length),
          _ViewButton(key: 'approved', label: 'Approved', count: approved.length),
          _ViewButton(key: 'rejected', label: 'Rejected', count: rejected.length),
          _ViewButton(key: 'notApplied', label: 'Not Applied', count: notApplied.length),
        ];

        return AppPage(
          children: [
            Text('Admin console', style: AppTheme.eyebrowStyle()),
            const SizedBox(height: 6),
            AppPanel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_activeProfile!.shortTitle,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(color: AppTheme.textMuted)),
                        const SizedBox(height: 6),
                        Text(
                          _activeProfile!.name,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text('${assignedStudents.length} students mapped here.',
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _activeProfile = null;
                      _passkey.clear();
                      _activeView = 'pending';
                    }),
                    icon: const Icon(Icons.logout),
                    label: const Text('Switch profile'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SummaryRow(buttons: viewButtons),
            const SizedBox(height: 20),
            _ViewToggle(
              buttons: viewButtons,
              activeKey: _activeView,
              onSelected: (value) => setState(() => _activeView = value),
            ),
            const SizedBox(height: 20),
            _buildActiveSection(
              pending: pending,
              approved: approved,
              rejected: rejected,
              notApplied: notApplied,
            ),
          ],
        );
      },
    );
  }

  Widget _buildActiveSection({
    required List<LeaveRequest> pending,
    required List<LeaveRequest> approved,
    required List<LeaveRequest> rejected,
    required List<StudentRecord> notApplied,
  }) {
    switch (_activeView) {
      case 'pending':
        if (pending.isEmpty) {
          return const _EmptyPanel(message: 'No pending items. Enjoy the calm.');
        }
        return _buildRequestColumn(
          pending,
          includeActions: true,
        );
      case 'approved':
        if (approved.isEmpty) {
          return const _EmptyPanel(message: 'Nothing approved yet.');
        }
        return _buildRequestColumn(approved);
      case 'rejected':
        if (rejected.isEmpty) {
          return const _EmptyPanel(message: 'No rejections so far.');
        }
        return _buildRequestColumn(rejected);
      case 'notApplied':
      default:
        if (notApplied.isEmpty) {
          return const _EmptyPanel(message: 'Everyone has submitted a form.');
        }
        return _buildNotAppliedPanel(notApplied);
    }
  }

  Widget _buildRequestColumn(List<LeaveRequest> requests,
      {bool includeActions = false}) {
    final roleLabel =
        WorkflowUtils.roleLabels[_activeProfile!.role] ?? _activeProfile!.role;
    return Column(
      children: requests
          .map(
            (request) => Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: RequestCard(
                request: request,
                selectedRole: roleLabel,
                dateFormatter: _dateFormatter,
                onApprove: includeActions
                    ? () => _service.updateApproval(
                          request: request,
                          role: _activeProfile!.role,
                          status: 'approved',
                        )
                    : null,
                onReject: includeActions
                    ? () => _service.updateApproval(
                          request: request,
                          role: _activeProfile!.role,
                          status: 'rejected',
                        )
                    : null,
                onMarkScanned: includeActions && _activeProfile!.role == 'gateStaff'
                    ? () => _service.markGateScan(request)
                    : null,
                onRecordEntry: includeActions && _activeProfile!.role == 'gateStaff'
                    ? () => _service.recordEntry(request)
                    : null,
                onRecordExit: includeActions && _activeProfile!.role == 'gateStaff'
                    ? () => _service.recordExit(request)
                    : null,
              ),
            ),
          )
          .toList(),
    );
  }

  bool _isRoleUnlocked(LeaveRequest request, String role) {
    final roleIndex = request.flow.indexOf(role);
    if (roleIndex == -1) {
      return false;
    }
    if (roleIndex == 0) {
      return true;
    }
    for (final prevRole in request.flow.take(roleIndex)) {
      if (request.approvalStatus(prevRole) != 'approved') {
        return false;
      }
    }
    return true;
  }

  Widget _buildNotAppliedPanel(List<StudentRecord> notApplied) {
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Students yet to apply',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          ...notApplied.map(
            (student) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(student.rollNumber,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Expanded(child: Text(student.name)),
                  Text(student.residence),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _attemptLogin() {
    AdminProfile? profile;
    try {
      profile = adminProfiles.firstWhere((item) =>
          item.id == _selectedAdminId && item.department == _selectedDepartment);
    } catch (_) {
      profile = null;
    }

    if (profile == null) {
      setState(() => _loginError = 'Select your portal.');
      return;
    }
    if (profile.passkey != _passkey.text.trim()) {
      setState(() => _loginError = 'Invalid passkey.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _activeProfile = profile;
      _loginError = null;
      _activeView = 'pending';
    });
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.buttons});

  final List<_ViewButton> buttons;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final hasBoundedWidth =
            constraints.hasBoundedWidth && constraints.maxWidth.isFinite;
        final width = hasBoundedWidth ? constraints.maxWidth : screenWidth;
        final isNarrow = width < 720;
        final tiles = buttons
            .map((button) =>
                _SummaryTile(label: button.label, value: button.count))
            .toList();
        if (isNarrow) {
          return Column(
            children: tiles
                .map((tile) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: tile,
                    ))
                .toList(),
          );
        }
        return SizedBox(
          width: width,
          child: Row(
            children: tiles
                .asMap()
                .entries
                .map(
                  (entry) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          right: entry.key == tiles.length - 1 ? 0 : 12),
                      child: entry.value,
                    ),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(withGlow: false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  fontSize: 11, letterSpacing: 3, color: AppTheme.textMuted)),
          const SizedBox(height: 10),
          Text(value.toString(),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({
    required this.buttons,
    required this.activeKey,
    required this.onSelected,
  });

  final List<_ViewButton> buttons;
  final String activeKey;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: buttons
          .map(
            (button) => _TogglePill(
              label: '${button.label} (${button.count})',
              selected: button.key == activeKey,
              onTap: () => onSelected(button.key),
            ),
          )
          .toList(),
    );
  }
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: selected ? AppTheme.accentPrimary : AppTheme.borderSoft),
          color: selected ? const Color(0x33274B6D) : const Color(0x150E1725),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: selected ? AppTheme.accentPrimary : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      child: Text(message,
          style: Theme.of(context)
              .textTheme
              .bodyLarge
              ?.copyWith(color: AppTheme.textMuted)),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? const Color(0xFFF87171) : const Color(0xFF34D399);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.7)),
        color: color.withOpacity(0.15),
      ),
      child: Text(
        message,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _ViewButton {
  const _ViewButton({required this.key, required this.label, required this.count});

  final String key;
  final String label;
  final int count;
}
