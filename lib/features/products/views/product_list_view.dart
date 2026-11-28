// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/product_list_controller.dart';
import '../models/product.dart';
import 'product_form_view.dart';

class ProductListView extends GetView<ProductListController> {
  const ProductListView({super.key});

  bool _canManageProducts() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role == AppRole.warehouse_officer || role == AppRole.admin;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products Catalog'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchField(
              hintText: 'Search products by name or SKU...',
              onChanged: controller.onSearch,
            ),
          ),
          Expanded(
            child: Obx(() {
              return PagedList<Product>(
                items: controller.products,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Products Found',
                emptyMessage: 'No products match your search query.',
                emptyIcon: Icons.category_outlined,
                itemBuilder: (context, product, index) {
                  return AppCard(
                    onTap: _canManageProducts()
                        ? () async {
                            final updated = await Get.to<Product?>(
                              () => ProductFormView(product: product),
                            );
                            if (updated != null) {
                              controller.refreshList();
                            }
                          }
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.category_rounded,
                                color: theme.colorScheme.onPrimaryContainer,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          product.sku,
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    product.name,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusChip(
                              status: product.isActive ? 'active' : 'inactive',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Reorder Level: ${product.reorderLevel} ${product.unit}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            MoneyText(
                              amount: product.unitPrice,
                              fontSize: 15,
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
      floatingActionButton: _canManageProducts()
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Get.to<Product?>(
                  () => const ProductFormView(),
                );
                if (created != null) {
                  controller.refreshList();
                }
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Product'),
            )
          : null,
    );
  }
}
