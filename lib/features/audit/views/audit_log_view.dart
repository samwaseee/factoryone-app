// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/audit_controller.dart';
import '../models/audit_log.dart';

class AuditLogView extends GetView<AuditController> {
  const AuditLogView({super.key});

  static String _formatDateOnly(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _AuditFilterSheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Audit Log'),
        actions: [
          Obx(() {
            final active = controller.hasActiveFilters;
            return Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.filter_list_rounded),
                  tooltip: 'Filter Audit Log',
                  onPressed: () => _showFilterSheet(context),
                ),
                if (active)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.errorColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
      body: Column(
        children: [
          // Active Filter Indicator bar
          Obx(() {
            final active = controller.hasActiveFilters;
            if (!active) return const SizedBox.shrink();
            final actionFilter = controller.filterAction.value;
            final labelText = actionFilter != null && actionFilter.isNotEmpty
                ? 'Action: $actionFilter'
                : 'Filters active';

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.primaryLight,
              child: Row(
                children: [
                  const Icon(Icons.filter_alt_rounded, size: 16, color: AppTheme.primaryAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      labelText,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: controller.clearFilters,
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Clear'),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  ),
                ],
              ),
            );
          }),
          Expanded(
            child: Obx(() {
              return PagedList<AuditLog>(
                items: controller.logs,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Audit Records',
                emptyMessage: 'There are no audit log records to display.',
                emptyIcon: Icons.fact_check_outlined,
                itemBuilder: (context, log, index) {
                  final summary = log.metadataSummary;

                  return AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                log.formattedAction,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              _formatTime(log.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.person_outline_rounded, size: 16, color: AppTheme.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${log.actorName ?? 'System'}${log.actorEmployeeId != null && log.actorEmployeeId!.isNotEmpty ? ' (ID: ${log.actorEmployeeId})' : ''}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (summary.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              summary,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  String _formatTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}

class _AuditFilterSheet extends StatefulWidget {
  const _AuditFilterSheet({required this.controller});

  final AuditController controller;

  @override
  State<_AuditFilterSheet> createState() => _AuditFilterSheetState();
}

class _AuditFilterSheetState extends State<_AuditFilterSheet> {
  DateTime? _fromDate;
  DateTime? _toDate;
  String? _selectedAction;

  static const List<Map<String, String>> knownActions = [
    {'key': 'user.register', 'label': 'Sign-up requested'},
    {'key': 'user.approve', 'label': 'User approved'},
    {'key': 'user.reject', 'label': 'User rejected'},
    {'key': 'user.update_role', 'label': 'Role changed'},
    {'key': 'user.disable', 'label': 'User disabled'},
    {'key': 'user.enable', 'label': 'User enabled'},
    {'key': 'auth.login', 'label': 'Login'},
    {'key': 'auth.login_failed', 'label': 'Login failed'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedAction = widget.controller.filterAction.value;
    if (_selectedAction != null && _selectedAction!.isEmpty) {
      _selectedAction = null;
    }
    if (widget.controller.filterFrom.value != null &&
        widget.controller.filterFrom.value!.isNotEmpty) {
      _fromDate = DateTime.tryParse(widget.controller.filterFrom.value!);
    }
    if (widget.controller.filterTo.value != null &&
        widget.controller.filterTo.value!.isNotEmpty) {
      _toDate = DateTime.tryParse(widget.controller.filterTo.value!);
    }
  }

  void _applyQuickRange(String range) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (range == 'today') {
      setState(() {
        _fromDate = today;
        _toDate = today;
      });
    } else if (range == 'week') {
      final monday = today.subtract(Duration(days: today.weekday - 1));
      setState(() {
        _fromDate = monday;
        _toDate = today;
      });
    } else if (range == 'month') {
      final firstOfMonth = DateTime(now.year, now.month, 1);
      setState(() {
        _fromDate = firstOfMonth;
        _toDate = today;
      });
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_fromDate ?? DateTime.now())
        : (_toDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Filter Audit Log',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              value: _selectedAction,
              decoration: const InputDecoration(
                labelText: 'Filter by Action',
                prefixIcon: Icon(Icons.bolt_rounded),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All actions'),
                ),
                ...knownActions.map((act) {
                  return DropdownMenuItem<String?>(
                    value: act['key'],
                    child: Text(act['label']!),
                  );
                }),
              ],
              onChanged: (val) => setState(() => _selectedAction = val),
            ),
            const SizedBox(height: 16),

            // Quick Date Range Chips
            const Text('Quick Date Ranges', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Today'),
                  onPressed: () => _applyQuickRange('today'),
                ),
                ActionChip(
                  label: const Text('This week'),
                  onPressed: () => _applyQuickRange('week'),
                ),
                ActionChip(
                  label: const Text('This month'),
                  onPressed: () => _applyQuickRange('month'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Date Pickers Row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(isFrom: true),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.borderColor),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('From Date', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            _fromDate != null ? AuditLogView._formatDateOnly(_fromDate!) : 'Select Date',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(isFrom: false),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.borderColor),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('To Date', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            _toDate != null ? AuditLogView._formatDateOnly(_toDate!) : 'Select Date',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      widget.controller.clearFilters();
                      Navigator.pop(context);
                    },
                    child: const Text('Clear Filters'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final fromStr = _fromDate != null ? AuditLogView._formatDateOnly(_fromDate!) : null;
                      final toStr = _toDate != null ? AuditLogView._formatDateOnly(_toDate!) : null;
                      widget.controller.setFilters(
                        action: _selectedAction,
                        from: fromStr,
                        to: toStr,
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
