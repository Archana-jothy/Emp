// Match get 4.7.3's package:flutter/material.dart Theme and Scaffold context.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models/employee_model.dart';
import 'employee_controller.dart';
import 'employee_form_dialog.dart';

class EmployeeListView extends GetView<EmployeeController> {
  const EmployeeListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.highlightGreenBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.highlightGreenBorder.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.groups_rounded,
                color: AppTheme.highlightGreenBadge,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Employee Management',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Obx(
                    () {
                      final mgr = controller.currentManager;
                      if (mgr == null) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        '${mgr.name} (${mgr.role})',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Backend API Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _showSettingsDialog(context),
          ),
          IconButton(
            tooltip: 'Refresh Employees',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: controller.loadEmployees,
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _confirmLogout(context),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          'Add Employee',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: controller.loadEmployees,
        color: AppTheme.highlightGreenBadge,
        child: Obx(() {
          final isLoading = controller.isLoading.value;
          final error = controller.errorMessage.value;
          final filtered = controller.filteredEmployees;
          final summary = controller.summary.value;

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HighlightLegendBanner(
                            highlightedCount: summary.seniorActive,
                          ),
                          const SizedBox(height: 16),
                          _SummaryBar(
                            summary: summary,
                            selectedFilter: controller.selectedFilter.value,
                            onSelectFilter: controller.selectFilter,
                          ),
                          const SizedBox(height: 16),
                          _SearchAndFilterBar(controller: controller),
                          const SizedBox(height: 16),
                          if (isLoading && controller.employees.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 64),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.highlightGreenBadge,
                                ),
                              ),
                            )
                          else if (error.isNotEmpty &&
                              controller.employees.isEmpty)
                            _ErrorStateCard(
                              message: error,
                              apiUrl: controller.currentApiUrl,
                              onRetry: controller.loadEmployees,
                              onConfigure: () => _showSettingsDialog(context),
                            )
                          else if (filtered.isEmpty)
                            _EmptyStateCard(
                              hasEmployees: controller.employees.isNotEmpty,
                              onResetFilters: () {
                                controller.clearSearch();
                                controller.selectFilter(EmployeeFilter.all);
                              },
                              onAddEmployee: () => _openForm(context),
                            )
                          else ...[
                            if (isLoading)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: LinearProgressIndicator(
                                  color: AppTheme.highlightGreenBadge,
                                  minHeight: 3,
                                ),
                              ),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final width = constraints.maxWidth;
                                final crossAxisCount = width >= 1024
                                    ? 3
                                    : width >= 660
                                        ? 2
                                        : 1;

                                if (crossAxisCount == 1) {
                                  return Column(
                                    children: [
                                      for (final emp in filtered) ...[
                                        _EmployeeCard(
                                          employee: emp,
                                          onEdit: () =>
                                              _openForm(context, employee: emp),
                                          onToggleStatus: () =>
                                              controller.toggleStatus(emp),
                                          onDelete: () =>
                                              _confirmDelete(context, emp),
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                    ],
                                  );
                                }

                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: filtered.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 14,
                                    mainAxisExtent: 236,
                                  ),
                                  itemBuilder: (context, index) {
                                    final emp = filtered[index];
                                    return _EmployeeCard(
                                      employee: emp,
                                      onEdit: () =>
                                          _openForm(context, employee: emp),
                                      onToggleStatus: () =>
                                          controller.toggleStatus(emp),
                                      onDelete: () =>
                                          _confirmDelete(context, emp),
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  void _openForm(BuildContext context, {Employee? employee}) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EmployeeFormDialog(employee: employee),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.logout();
    }
  }

  Future<void> _confirmDelete(BuildContext context, Employee employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Employee'),
        content: Text(
          'Are you sure you want to remove "${employee.name}" from PostgreSQL?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteEmployee(employee);
    }
  }

  Future<void> _showSettingsDialog(BuildContext context) async {
    final urlCtrl = TextEditingController(text: controller.currentApiUrl);
    String testResult = '';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Backend API URL'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Use localhost for Chrome Web, 10.0.2.2 for Android Emulator, or your PC LAN IP for a physical phone.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'PHP API Endpoint',
                    hintText: 'http://localhost:8000/api.php',
                  ),
                ),
                if (testResult.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    testResult,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: testResult.startsWith('Connected')
                          ? AppTheme.highlightGreenText
                          : const Color(0xFFB91C1C),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                controller.setApiUrl(urlCtrl.text);
                final res = await controller.testConnection();
                setState(() => testResult = res);
              },
              child: const Text('Test'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.highlightGreenBadge,
              ),
              onPressed: () {
                controller.updateApiUrlAndReconnect(urlCtrl.text);
                Navigator.of(ctx).pop();
              },
              child: const Text('Save & Reload'),
            ),
          ],
        ),
      ),
    );
    urlCtrl.dispose();
  }
}

class _HighlightLegendBanner extends StatelessWidget {
  const _HighlightLegendBanner({required this.highlightedCount});

  final int highlightedCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.highlightGreenBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.highlightGreenBorder.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: const BoxDecoration(
              color: AppTheme.highlightGreenBadge,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppTheme.highlightGreenText,
                ),
                children: [
                  TextSpan(
                    text: 'Green Highlight Rule: ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text:
                        'Active employees with strictly more than 5 years of tenure are highlighted in green.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.highlightGreenBadge,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$highlightedCount matched',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({
    required this.summary,
    required this.selectedFilter,
    required this.onSelectFilter,
  });

  final EmployeeSummary summary;
  final EmployeeFilter selectedFilter;
  final ValueChanged<EmployeeFilter> onSelectFilter;

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        label: 'Total Employees',
        count: summary.total,
        icon: Icons.people_outline,
        accent: AppTheme.accent,
        bg: Colors.white,
        filter: EmployeeFilter.all,
      ),
      (
        label: 'Active • >5 Years',
        count: summary.seniorActive,
        icon: Icons.workspace_premium_outlined,
        accent: AppTheme.highlightGreenBadge,
        bg: AppTheme.highlightGreenBg,
        filter: EmployeeFilter.seniorActive,
      ),
      (
        label: 'Active',
        count: summary.active,
        icon: Icons.check_circle_outline,
        accent: const Color(0xFF0284C7),
        bg: Colors.white,
        filter: EmployeeFilter.active,
      ),
      (
        label: 'Inactive',
        count: summary.inactive,
        icon: Icons.pause_circle_outline,
        accent: const Color(0xFFDC2626),
        bg: Colors.white,
        filter: EmployeeFilter.inactive,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 600;
        final crossAxisCount = isCompact ? 2 : 4;
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 86,
          children: cards.map((item) {
            final isSelected = selectedFilter == item.filter;
            return InkWell(
              onTap: () => onSelectFilter(item.filter),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: item.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? item.accent : AppTheme.border,
                    width: isSelected ? 1.8 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: item.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, color: item.accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.count}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({required this.controller});

  final EmployeeController controller;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 240, maxWidth: 420),
          child: Obx(
            () => TextField(
              controller: controller.searchController,
              onChanged: controller.updateSearch,
              decoration: InputDecoration(
                hintText: 'Search name, email, department, role...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: controller.searchQuery.value.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: controller.clearSearch,
                      )
                    : null,
              ),
            ),
          ),
        ),
        Obx(
          () => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: EmployeeFilter.values.map((filter) {
              final selected = controller.selectedFilter.value == filter;
              final isGreenChip = filter == EmployeeFilter.seniorActive;
              return ChoiceChip(
                label: Text(filter.label),
                selected: selected,
                onSelected: (_) => controller.selectFilter(filter),
                selectedColor: isGreenChip
                    ? AppTheme.highlightGreenBadge
                    : AppTheme.primary,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                side: BorderSide(
                  color: selected
                      ? Colors.transparent
                      : isGreenChip
                          ? AppTheme.highlightGreenBorder
                          : AppTheme.border,
                ),
                checkmarkColor: Colors.white,
                backgroundColor: isGreenChip
                    ? AppTheme.highlightGreenBg
                    : Colors.white,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({
    required this.employee,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  final Employee employee;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final highlighted = employee.isHighlighted;
    final active = employee.isActive;

    final cardBg = highlighted
        ? AppTheme.highlightGreenBg
        : active
            ? Colors.white
            : AppTheme.inactiveBg;

    final cardBorder = highlighted
        ? AppTheme.highlightGreenBorder
        : AppTheme.border;

    final avatarBg = highlighted
        ? AppTheme.highlightGreenBadge
        : active
            ? AppTheme.accent
            : const Color(0xFF94A3B8);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cardBorder,
          width: highlighted ? 1.8 : 1.0,
        ),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: AppTheme.highlightGreenBorder.withValues(alpha: 0.14),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: avatarBg,
                child: Text(
                  employee.initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: highlighted
                            ? AppTheme.highlightGreenText
                            : AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${employee.designation} • ${employee.department}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusBadge(employee: employee),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            children: [
              _InfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Joined ${employee.formattedJoiningDate}',
                trailing: employee.tenureLabel,
                highlight: highlighted,
              ),
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.mail_outline,
                label: employee.email.isNotEmpty
                    ? employee.email
                    : 'No email provided',
                trailing: employee.formattedSalary,
                highlight: highlighted,
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              if (highlighted)
                const Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: AppTheme.highlightGreenBadge,
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Active > 5 years',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.highlightGreenText,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Expanded(
                  child: Text(
                    'ID #${employee.id}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              IconButton(
                tooltip: employee.isActive ? 'Mark Inactive' : 'Mark Active',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  employee.isActive
                      ? Icons.toggle_on_rounded
                      : Icons.toggle_off_rounded,
                  size: 28,
                  color: employee.isActive
                      ? AppTheme.highlightGreenBadge
                      : const Color(0xFF94A3B8),
                ),
                onPressed: onToggleStatus,
              ),
              IconButton(
                tooltip: 'Edit Employee',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 19),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Delete Employee',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline,
                  size: 19,
                  color: Color(0xFFDC2626),
                ),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    if (employee.isHighlighted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.highlightGreenBadge,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          '5+ Yrs Active',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    if (employee.isActive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFE0F2FE),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Active',
          style: TextStyle(
            color: Color(0xFF0369A1),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.inactiveBadgeBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Inactive',
        style: TextStyle(
          color: AppTheme.inactiveBadgeText,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.trailing,
    required this.highlight,
  });

  final IconData icon;
  final String label;
  final String trailing;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final textColor =
        highlight ? AppTheme.highlightGreenText : AppTheme.textSecondary;
    return Row(
      children: [
        Icon(icon, size: 15, color: textColor),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: textColor),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          trailing,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: highlight
                ? AppTheme.highlightGreenBadge
                : AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  const _ErrorStateCard({
    required this.message,
    required this.apiUrl,
    required this.onRetry,
    required this.onConfigure,
  });

  final String message;
  final String apiUrl;
  final VoidCallback onRetry;
  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 48,
            color: Color(0xFFDC2626),
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to Load Employees',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          SelectableText(
            'Endpoint: $apiUrl\nStart backend: php -S 0.0.0.0:8000 -t backend',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onConfigure,
                icon: const Icon(Icons.settings_outlined),
                label: const Text('Change API URL'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.highlightGreenBadge,
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.hasEmployees,
    required this.onResetFilters,
    required this.onAddEmployee,
  });

  final bool hasEmployees;
  final VoidCallback onResetFilters;
  final VoidCallback onAddEmployee;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.person_search_outlined,
            size: 48,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            hasEmployees
                ? 'No employees match your filter'
                : 'No employees found in Emp table',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasEmployees
                ? 'Try clearing your search or switching filter chips.'
                : 'Add your first employee or seed PostgreSQL using backend/setup_emp.sql.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 18),
          if (hasEmployees)
            OutlinedButton.icon(
              onPressed: onResetFilters,
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Reset Filters'),
            )
          else
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.highlightGreenBadge,
              ),
              onPressed: onAddEmployee,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Add Employee'),
            ),
        ],
      ),
    );
  }
}
