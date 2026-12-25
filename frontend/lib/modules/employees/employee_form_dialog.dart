// Match get 4.7.3's package:flutter/material.dart Theme and Dialog context.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models/employee_model.dart';
import 'employee_controller.dart';

class EmployeeFormDialog extends StatefulWidget {
  const EmployeeFormDialog({super.key, this.employee});

  final Employee? employee;

  bool get isEdit => employee != null;

  @override
  State<EmployeeFormDialog> createState() => _EmployeeFormDialogState();
}

class _EmployeeFormDialogState extends State<EmployeeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = Get.find<EmployeeController>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _deptCtrl;
  late final TextEditingController _designationCtrl;
  late final TextEditingController _salaryCtrl;

  DateTime? _joiningDate;
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    final emp = widget.employee;
    _nameCtrl = TextEditingController(text: emp?.name ?? '');
    _emailCtrl = TextEditingController(text: emp?.email ?? '');
    _deptCtrl = TextEditingController(text: emp?.department ?? '');
    _designationCtrl = TextEditingController(text: emp?.designation ?? '');
    _salaryCtrl = TextEditingController(
      text: emp?.salary != null ? emp!.salary!.toStringAsFixed(0) : '',
    );
    _joiningDate = emp?.joiningDate ?? DateTime.now();
    _isActive = emp?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _deptCtrl.dispose();
    _designationCtrl.dispose();
    _salaryCtrl.dispose();
    super.dispose();
  }

  bool get _willHighlight {
    return _isActive && Employee.computeOverFiveYears(_joiningDate);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _joiningDate ?? now,
      firstDate: DateTime(1970),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _joiningDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_joiningDate == null) return;

    final salaryText = _salaryCtrl.text.trim();
    final salary = salaryText.isEmpty ? null : double.tryParse(salaryText);
    final tenure = Employee.computeTenureParts(_joiningDate);
    final overFive = Employee.computeOverFiveYears(_joiningDate);

    final payload = Employee(
      id: widget.employee?.id ?? 0,
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      department: _deptCtrl.text.trim().isEmpty
          ? 'General'
          : _deptCtrl.text.trim(),
      designation: _designationCtrl.text.trim().isEmpty
          ? 'Employee'
          : _designationCtrl.text.trim(),
      salary: salary,
      joiningDate: _joiningDate,
      isActive: _isActive,
      yearsCompleted: tenure.years,
      monthsCompleted: tenure.months,
      overFiveYears: overFive,
      isHighlighted: _isActive && overFive,
    );

    final ok = await _controller.saveEmployee(payload, isEdit: widget.isEdit);
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateText = _joiningDate != null
        ? DateFormat('dd MMM yyyy').format(_joiningDate!)
        : 'Select date';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.highlightGreenBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.badge_outlined,
                        color: AppTheme.highlightGreenBadge,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.isEdit ? 'Edit Employee' : 'Add Employee',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name *',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return null;
                    if (!GetUtils.isEmail(text)) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _deptCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Department',
                          prefixIcon: Icon(Icons.apartment_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _designationCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Designation',
                          prefixIcon: Icon(Icons.work_outline),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _salaryCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Salary (optional)',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return null;
                    final parsed = double.tryParse(text);
                    if (parsed == null || parsed < 0) {
                      return 'Enter a valid non-negative number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Joining Date *',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                      suffixIcon: Icon(Icons.edit_calendar_outlined),
                    ),
                    child: Text(
                      dateText,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: _willHighlight
                        ? AppTheme.highlightGreenBg
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _willHighlight
                          ? AppTheme.highlightGreenBorder
                          : AppTheme.border,
                    ),
                  ),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Active Employee',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      _willHighlight
                          ? 'Will be highlighted in GREEN (>5 yrs & active)'
                          : 'Not highlighted in green',
                      style: TextStyle(
                        fontSize: 12,
                        color: _willHighlight
                            ? AppTheme.highlightGreenText
                            : AppTheme.textSecondary,
                      ),
                    ),
                    activeThumbColor: AppTheme.highlightGreenBadge,
                    value: _isActive,
                    onChanged: (value) => setState(() => _isActive = value),
                  ),
                ),
                const SizedBox(height: 20),
                Obx(
                  () => Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _controller.isSubmitting.value
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.highlightGreenBadge,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed:
                            _controller.isSubmitting.value ? null : _submit,
                        icon: _controller.isSubmitting.value
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          widget.isEdit ? 'Save Changes' : 'Add Employee',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
