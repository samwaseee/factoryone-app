import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/features/dashboard/models/dashboard_summary.dart';

void main() {
  group('DashboardSummary Model Tests', () {
    test('DashboardSummary.fromJson parses all sections correctly when non-null', () {
      final json = {
        'as_of': '2026-11-28T15:00:00.000Z',
        'sales': {
          'today_total': '190000.00',
          'month_total': '950000.00',
          'today_orders': 2,
          'month_orders': 10,
        },
        'collections': {
          'today_total': '50000.00',
          'month_total': '300000.00',
        },
        'receivables': {
          'total_outstanding': '140000.00',
          'customers_with_dues': 3,
        },
        'inventory': {
          'low_stock_count': 1,
          'low_stock_items': [
            {
              'warehouse_id': 2,
              'warehouse_name': 'Depot',
              'product_id': 1,
              'sku': 'TMT-10',
              'product_name': 'TMT Bar',
              'quantity': '12.000',
              'reorder_level': '20.000',
              'unit': 'tonne'
            }
          ]
        },
        'transfers': {
          'pending_count': 2,
        }
      };

      final summary = DashboardSummary.fromJson(json);
      expect(summary.asOf, '2026-11-28T15:00:00.000Z');
      expect(summary.sales?.todayTotal, '190000.00');
      expect(summary.sales?.todayOrders, 2);
      expect(summary.collections?.todayTotal, '50000.00');
      expect(summary.receivables?.totalOutstanding, '140000.00');
      expect(summary.inventory?.lowStockCount, 1);
      expect(summary.inventory?.lowStockItems.first.sku, 'TMT-10');
      expect(summary.transfers?.pendingCount, 2);
    });

    test('DashboardSummary.fromJson handles null sections correctly (e.g. sales_officer or warehouse_officer roles)', () {
      final jsonSalesOfficer = {
        'as_of': '2026-11-28T15:00:00.000Z',
        'sales': {
          'today_total': '190000.00',
          'month_total': '950000.00',
          'today_orders': 2,
          'month_orders': 10,
        },
        'collections': {
          'today_total': '50000.00',
          'month_total': '300000.00',
        },
        'receivables': {
          'total_outstanding': '140000.00',
          'customers_with_dues': 3,
        },
        'inventory': null,
        'transfers': null,
      };

      final summarySO = DashboardSummary.fromJson(jsonSalesOfficer);
      expect(summarySO.sales, isNotNull);
      expect(summarySO.inventory, isNull);
      expect(summarySO.transfers, isNull);

      final jsonWarehouseOfficer = {
        'as_of': '2026-11-28T15:00:00.000Z',
        'sales': null,
        'collections': null,
        'receivables': null,
        'inventory': {
          'low_stock_count': 1,
          'low_stock_items': []
        },
        'transfers': {
          'pending_count': 1,
        }
      };

      final summaryWO = DashboardSummary.fromJson(jsonWarehouseOfficer);
      expect(summaryWO.sales, isNull);
      expect(summaryWO.collections, isNull);
      expect(summaryWO.receivables, isNull);
      expect(summaryWO.inventory, isNotNull);
      expect(summaryWO.transfers, isNotNull);
    });
  });
}
