// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/customer_list_controller.dart';
import '../models/customer.dart';
import 'customer_detail_view.dart';
import 'customer_form_view.dart';

class CustomerListView extends StatelessWidget {
  const CustomerListView({super.key});

  bool _canManageCustomers() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role == AppRole.sales_officer ||
        role == AppRole.manager ||
        role == AppRole.admin;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(CustomerListController());
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchField(
              hintText: 'Search customers by name...',
              onChanged: controller.onSearch,
            ),
          ),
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Credit Limit',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            MoneyText(
                              amount: customer.creditLimit,
                              fontSize: 13,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ),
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
}
