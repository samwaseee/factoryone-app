import 'package:decimal/decimal.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/permissions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/customer_list_controller.dart';
import '../models/customer.dart';
import 'customer_detail_view.dart';
import 'customer_form_view.dart';

class CustomerListView extends StatefulWidget {
  const CustomerListView({super.key});

  @override
  State<CustomerListView> createState() => _CustomerListViewState();
}

class _CustomerListViewState extends State<CustomerListView> {
  CustomerListController get controller => Get.find<CustomerListController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = Get.arguments;
      if (args is Map) {
        final hasDues = args['hasDues'] == true || args['has_dues'] == true;
        final sort = args['sort']?.toString();
        controller.applyFilters(
          hasDues: hasDues ? true : null,
          sort: sort == 'dues' || sort == 'name' ? sort : null,
        );
      }
    });
  }

  bool _canManageCustomers() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canManageCustomers(role);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SearchField(
              hintText: 'Search by name or phone',
              onChanged: controller.onSearch,
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Obx(() {
              final hasDues = controller.hasDuesOnly.value;
              final sort = controller.sortBy.value;
              return Row(
                children: [
                  FilterChip(
                    key: const Key('customers-has-dues-filter'),
                    label: const Text('Has dues'),
                    selected: hasDues,
                    showCheckmark: false,
                    selectedColor: AppTheme.primaryColor,
                    labelStyle: TextStyle(
                      color: hasDues ? Colors.white : AppTheme.textPrimary,
                      fontWeight: hasDues ? FontWeight.bold : FontWeight.w500,
                    ),
                    onSelected: controller.setHasDues,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Sort:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Name'),
                    selected: sort == 'name',
                    showCheckmark: false,
                    selectedColor: AppTheme.primaryColor,
                    labelStyle: TextStyle(
                      color: sort == 'name' ? Colors.white : AppTheme.textPrimary,
                      fontWeight: sort == 'name' ? FontWeight.bold : FontWeight.w500,
                    ),
                    onSelected: (_) => controller.setSort('name'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    key: const Key('customers-sort-dues'),
                    label: const Text('Highest due'),
                    selected: sort == 'dues',
                    showCheckmark: false,
                    selectedColor: AppTheme.primaryColor,
                    labelStyle: TextStyle(
                      color: sort == 'dues' ? Colors.white : AppTheme.textPrimary,
                      fontWeight: sort == 'dues' ? FontWeight.bold : FontWeight.w500,
                    ),
                    onSelected: (_) => controller.setSort('dues'),
                  ),
                ],
              );
            }),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Obx(() {
              return PagedList<Customer>(
                items: controller.customers,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Customers Found',
                emptyMessage: 'No customers match your search query.',
                emptyIcon: Icons.people_outline_rounded,
                itemBuilder: (context, customer, index) {
                  return AppCard(
                    onTap: () {
                      Get.to<void>(() => CustomerDetailView(customerId: customer.id));
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: theme.colorScheme.primaryContainer,
                              child: Text(
                                customer.name.isNotEmpty
                                    ? customer.name[0].toUpperCase()
                                    : 'C',
                                style: TextStyle(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    customer.name,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (customer.phone != null && customer.phone!.isNotEmpty)
                                    Text(
                                      customer.phone!,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            StatusChip(
                              status: customer.isActive ? 'active' : 'inactive',
                            ),
                          ],
                        ),
                        if (customer.address != null && customer.address!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 16,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  customer.address!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        _buildDueSummary(context, customer),
                      ],
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: _canManageCustomers()
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Get.to<Customer?>(
                  () => const CustomerFormView(),
                );
                if (result != null) {
                  controller.refreshList();
                }
              },
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Add Customer'),
            )
          : null,
    );
  }

  Widget _buildDueSummary(BuildContext context, Customer customer) {
    final theme = Theme.of(context);
    final outstanding = customer.outstanding;
    final myOutstanding = customer.myOutstanding;
    final hasBoth = outstanding != null && myOutstanding != null;
    final differs = hasBoth &&
        (Decimal.tryParse(outstanding.trim()) ?? Decimal.zero) !=
            (Decimal.tryParse(myOutstanding.trim()) ?? Decimal.zero);

    final primaryLabel = differs ? 'Yours' : 'Amount Due';
    final primaryAmount = myOutstanding ?? outstanding ?? '0.00';

    final available = customer.availableCredit;
    final availableDec = available == null ? null : Decimal.tryParse(available.trim());
    final isOverLimit = availableDec != null && availableDec < Decimal.zero;
    final overLimitAmount = isOverLimit ? (availableDec.abs()).toString() : null;

    Widget moneyRow(String label, String amount, {Color? color, bool primary = false}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              label,
              style: (primary ? theme.textTheme.bodyMedium : theme.textTheme.bodySmall)?.copyWith(
                color: primary ? theme.colorScheme.onSurface : theme.colorScheme.outline,
                fontWeight: primary ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            MoneyText(
              amount: amount,
              fontSize: primary ? 16 : 13,
              fontWeight: primary ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        moneyRow(primaryLabel, primaryAmount, color: Colors.deepOrange, primary: true),
        if (differs) moneyRow('Total', outstanding, color: Colors.deepOrange),
        moneyRow('Available Credit', available ?? '—',
            color: isOverLimit ? Colors.red.shade700 : theme.colorScheme.primary),
        if (isOverLimit)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: Colors.red.shade700),
                Text(
                  'Over limit by',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.red.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                MoneyText(
                  amount: overLimitAmount,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.red.shade700,
                ),
              ],
            ),
          ),
        moneyRow('Credit Limit', customer.creditLimit, color: theme.colorScheme.onSurfaceVariant),
      ],
    );
  }
}
