import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/admin_config.dart';
import '../data/roster.dart';
import '../models/leave_request.dart';
import '../services/supabase_service.dart';
import '../styles/app_theme.dart';
import '../utils/roll.dart';
import '../utils/workflow.dart';
import '../widgets/app_page.dart';
import '../widgets/app_panel.dart';

class ApplyPage extends StatefulWidget {
  const ApplyPage({super.key});

  @override
  State<ApplyPage> createState() => _ApplyPageState();
}

class _ApplyPageState extends State<ApplyPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = SupabaseService();

  final _studentName = TextEditingController();
  final _rollNumber = TextEditingController();
  final _department = TextEditingController(text: 'AI & DS');
  final _year = TextEditingController(text: '2nd Year');
  final _section = TextEditingController(text: 'C');
  final _reason = TextEditingController();
  final _address = TextEditingController();
  final _studentPhone = TextEditingController();
  final _parentPhone = TextEditingController();

  DateTime _formDate = DateTime.now();
  DateTime _returnDate = DateTime.now().add(const Duration(days: 1));
  String _gender = 'male';
  String _residence = 'hosteller';
  bool _submitting = false;
  String? _status;
  String? _error;
  String _normalizedRoll = '';

  final _wireFormatter = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    _rollNumber.addListener(_handleRollChange);
  }

  @override
  void dispose() {
    _rollNumber.removeListener(_handleRollChange);
    _studentName.dispose();
    _rollNumber.dispose();
    _department.dispose();
    _year.dispose();
    _section.dispose();
    _reason.dispose();
    _address.dispose();
    _studentPhone.dispose();
    _parentPhone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flow = SupabaseService.deriveFlow(_gender, _residence);
    final dayCount = (_returnDate.difference(_formDate).inDays + 1).clamp(1, 365);
    final dayScholarBlocked = _dayScholarBlocked;

    return AppPage(
      children: [
        Text('Apply for leave', style: AppTheme.eyebrowStyle()),
        const SizedBox(height: 6),
        Text(
          'Match the exe workflow: log your travel, auto-fill roster data, and preview approvals.',
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 20),
        AppPanel(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Chip(label: Text('$dayCount day plan')),
                const SizedBox(height: 16),
                if (dayScholarBlocked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _BlockedBanner(
                      message:
                          'This portal currently supports hostellers only. Contact your department office to lodge a day scholar request.',
                    ),
                  ),
                _buildTextField(_studentName, 'Student name', readOnly: _hasRosterMatch),
                _buildTextField(
                  _rollNumber,
                  'Roll number',
                  hintText: '24AD146',
                  textCapitalization: TextCapitalization.characters,
                ),
                Row(
                  children: [
                    Expanded(child: _buildTextField(_year, 'Year', readOnly: _hasRosterMatch)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildTextField(_section, 'Section', readOnly: _hasRosterMatch)),
                  ],
                ),
                _buildTextField(_department, 'Department', readOnly: _hasRosterMatch),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _gender,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Gender'),
                        items: const [
                          DropdownMenuItem(
                            value: 'male',
                            child: Text('Male', overflow: TextOverflow.ellipsis),
                          ),
                          DropdownMenuItem(
                            value: 'female',
                            child: Text('Female', overflow: TextOverflow.ellipsis),
                          ),
                        ],
                        onChanged: _hasRosterMatch ? null : (value) => setState(() => _gender = value ?? 'male'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _residence,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Residence'),
                        items: const [
                          DropdownMenuItem(
                            value: 'hosteller',
                            child: Text('Hosteller', overflow: TextOverflow.ellipsis),
                          ),
                          DropdownMenuItem(
                            value: 'dayscholar',
                            child: Text('Day scholar', overflow: TextOverflow.ellipsis),
                          ),
                        ],
                        onChanged: _hasRosterMatch ? null : (value) => setState(() => _residence = value ?? 'hosteller'),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _DatePickerField(
                        label: 'Form date',
                        value: _formDate,
                        onChanged: (value) => setState(() => _formDate = value),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DatePickerField(
                        label: 'Return date',
                        value: _returnDate.isBefore(_formDate) ? _formDate : _returnDate,
                        firstDate: _formDate,
                        onChanged: (value) => setState(() {
                          _returnDate = value.isBefore(_formDate) ? _formDate : value;
                        }),
                      ),
                    ),
                  ],
                ),
                _buildTextField(_reason, 'Reason for leave', maxLines: 3),
                _buildTextField(_address, 'Address for communication', maxLines: 3),
                _buildTextField(
                  _studentPhone,
                  'Student mobile number',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  hintText: '10-digit number',
                  validator: _validatePhone,
                ),
                _buildTextField(
                  _parentPhone,
                  'Parent mobile number',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  hintText: '10-digit number',
                  validator: _validatePhone,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _submitting || dayScholarBlocked ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send),
                  label: Text(_submitting ? 'Submitting...' : 'Submit leave form'),
                ),
                if (_status != null) ...[
                  const SizedBox(height: 12),
                  _StatusBanner(message: _status!),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  _StatusBanner(message: _error!, isError: true),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Approval preview',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: flow
                    .map(
                      (role) => _ApproverCard(
                        label: WorkflowUtils.roleLabels[role] ?? role,
                        name: _approverName(role),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool get _hasRosterMatch =>
      _normalizedRoll.isNotEmpty && getStudentByRoll(_normalizedRoll) != null;

  bool get _dayScholarBlocked {
    if (!_hasRosterMatch) {
      return false;
    }
    final student = getStudentByRoll(_normalizedRoll);
    return student?.residence == 'dayscholar';
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    bool readOnly = false,
    int maxLines = 1,
    String? hintText,
    TextCapitalization textCapitalization = TextCapitalization.none,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label, hintText: hintText),
        readOnly: readOnly,
        maxLines: maxLines,
        textCapitalization: textCapitalization,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator ?? (value) => (value == null || value.trim().isEmpty) ? 'Required' : null,
      ),
    );
  }

  void _handleRollChange() {
    final normalized = RollUtils.normalize(_rollNumber.text);
    setState(() {
      _normalizedRoll = normalized;
    });
    if (normalized.isEmpty) {
      return;
    }
    final student = getStudentByRoll(normalized);
    if (student == null) {
      return;
    }
    _studentName.text = student.name;
    _department.text = student.department;
    _year.text = student.year;
    _section.text = student.section;
    _gender = student.gender;
    _residence = student.residence;
    setState(() {});
  }

  Future<void> _submit() async {
    if (_dayScholarBlocked) {
      setState(() {
        _error = 'Only hostellers can use this portal. Contact your class advisor for day scholar requests.';
      });
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _submitting = true;
      _status = null;
      _error = null;
    });

    final draft = LeaveRequestDraft(
      studentName: _studentName.text.trim(),
      studentRoll: RollUtils.normalize(_rollNumber.text),
      studentPhone: _cleanPhone(_studentPhone.text),
      parentPhone: _cleanPhone(_parentPhone.text),
      department: _department.text.trim(),
      year: _year.text.trim(),
      section: _section.text.trim(),
      formDate: _wireFormatter.format(_formDate),
      returnDate: _wireFormatter.format(_returnDate),
      reason: _reason.text.trim(),
      address: _address.text.trim(),
      gender: _gender,
      residence: _residence,
    );

    try {
      await _service.createRequest(draft);
      setState(() {
        _status = 'Leave form submitted. Track progress from the Student tab.';
        _reason.clear();
        _address.clear();
      });
    } catch (_) {
      setState(() {
        _error = 'Unable to submit form. Please retry.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _approverName(String role) {
    if (_normalizedRoll.isEmpty) {
      return 'Enter roll number to view assignment';
    }
    final profile = resolveProfileForRole(role, _normalizedRoll, _gender, _residence);
    return profile?.name ?? 'Auto assignment when submitting';
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    final digitsOnly = _cleanPhone(value);
    if (digitsOnly.length != 10) {
      return 'Enter 10 digits';
    }
    return null;
  }

  String _cleanPhone(String input) => input.replaceAll(RegExp(r'\D'), '');
}

class _BlockedBanner extends StatelessWidget {
  const _BlockedBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x33F87171)),
        color: const Color(0x19B91C1C),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Color(0xFFF87171), fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
  });

  final String label;
  final DateTime value;
  final DateTime? firstDate;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _selectDate(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderSoft),
          color: const Color(0xB5020617),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label.toUpperCase(),
                style: const TextStyle(fontSize: 11, letterSpacing: 2, color: AppTheme.textMuted)),
            const SizedBox(height: 8),
            Text(DateFormat('dd MMM yyyy').format(value),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value,
      firstDate: firstDate ?? today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) {
      onChanged(picked);
    }
  }
}

class _ApproverCard extends StatelessWidget {
  const _ApproverCard({required this.label, required this.name});

  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSoft),
        color: const Color(0xB5020617),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: const TextStyle(fontSize: 11, letterSpacing: 2, color: AppTheme.textMuted)),
          const SizedBox(height: 8),
          Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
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
        color: color.withOpacity(0.12),
      ),
      child: Text(message, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }
}
