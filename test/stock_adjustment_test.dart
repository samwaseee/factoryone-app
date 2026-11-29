// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/core/api/api_exception.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/permissions.dart';
import 'package:factoryone/core/widgets/dialog_title_row.dart';
import 'package:factoryone/features/adjustments/controllers/adjustment_controller.dart';
import 'package:factoryone/features/adjustments/models/stock_adjustment.dart';
import 'package:factoryone/features/adjustments/repositories/adjustment_repository.dart';
import 'package:factoryone/features/adjustments/views/adjust_stock_sheet.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:factoryone/features/availability/repositories/availability_repository.dart';
import 'package:factoryone/features/stock/controllers/stock_controller.dart';
import 'package:factoryone/features/stock/models/stock_item.dart';
import 'package:factoryone/features/stock/models/warehouse.dart';
import 'package:factoryone/features/stock/repositories/stock_repository.dart';
import 'package:factoryone/features/stock/views/stock_view.dart';

class FakeAdjustmentHttpClientAdapter implements HttpClientAdapter {
  RequestOptions? capturedOptions;
  dynamic capturedData;
  int responseStatusCode = 200;
  Map<String, dynamic>? customResponseData;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedOptions = options;
    capturedData = options.data;

    final responseBody = jsonEncode(customResponseData ?? {
      'success': true,
      'data': {
        'balance': '239.500',
        'movement': {
          'id': '101',
          'warehouse_id': 1,
          'product_id': 2,
          'movement_type': 'adjustment',
          'quantity_change': '-0.500',
          'balance_after': '239.500',
        },
      },
      'message': 'Stock adjusted successfully',
    });

    return ResponseBody.fromString(
      responseBody,
      responseStatusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeAdjustmentRepository extends AdjustmentRepository {
  bool shouldThrow409 = false;
  String errorMessage409 = 'Stock adjustment would result in negative stock balance';
  Map<String, dynamic>? lastPayload;

  @override
  Future<StockAdjustmentResult> createAdjustment({
    required int warehouseId,
    required int productId,
    required String quantityChange,
    required String reason,
  }) async {
    lastPayload = {
      'warehouse_id': warehouseId,
      'product_id': productId,
      'quantity_change': quantityChange,
      'reason': reason,
    };

    if (shouldThrow409) {
      throw ApiException(
        statusCode: 409,
        message: errorMessage409,
      );
    }

    return const StockAdjustmentResult(
      balance: '120.000',
      movement: null,
    );
  }
}

class FakeAvailabilityRepository extends AvailabilityRepository {
  @override
  Future<StockAvailabilityPaginatedResponse> getAvailability({
    int? warehouseId,
    int? productId,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    return const StockAvailabilityPaginatedResponse(
      items: [
        StockAvailability(
          warehouseId: 1,
          warehouseName: 'Main WH',
          productId: 2,
          sku: 'STEEL-01',
          productName: 'Steel Rod 12mm',
          unit: 'tonne',
          unitPrice: '85000.00',
          availableQuantity: '10.000',
          availabilityStatus: 'in_stock',
        ),
      ],
      page: 1,
      limit: 20,
      total: 1,
    );
  }
}

class FakeStockRepository extends StockRepository {
  @override
  Future<List<Warehouse>> getWarehouses() async {
    return const [
      Warehouse(id: 1, name: 'Main WH', location: 'Dhaka', isActive: true),
      Warehouse(id: 2, name: 'Secondary WH', location: 'Chittagong', isActive: true),
    ];
  }

  @override
  Future<StockPaginatedResponse> getStock({
    int? warehouseId,
    int? productId,
    int page = 1,
    int limit = 20,
  }) async {
    return const StockPaginatedResponse(
      items: [],
      page: 1,
      limit: 20,
      total: 0,
    );
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  group('Decimal Sign Conversion Tests', () {
    test('Positive quantity with Increase direction converts to unsigned 3-decimal string', () {
      final q1 = Decimal.parse('0.5');
      expect(toSignedQuantityChange(q1, AdjustmentDirection.increase), '0.500');

      final q2 = Decimal.parse('10');
      expect(toSignedQuantityChange(q2, AdjustmentDirection.increase), '10.000');

      final q3 = Decimal.parse('1.234');
      expect(toSignedQuantityChange(q3, AdjustmentDirection.increase), '1.234');

      final q4 = Decimal.parse('0.001');
      expect(toSignedQuantityChange(q4, AdjustmentDirection.increase), '0.001');
    });

    test('Positive quantity with Decrease direction converts to negative signed 3-decimal string', () {
      final q1 = Decimal.parse('0.5');
      expect(toSignedQuantityChange(q1, AdjustmentDirection.decrease), '-0.500');

      final q2 = Decimal.parse('10');
      expect(toSignedQuantityChange(q2, AdjustmentDirection.decrease), '-10.000');

      final q3 = Decimal.parse('1.234');
      expect(toSignedQuantityChange(q3, AdjustmentDirection.decrease), '-1.234');

      final q4 = Decimal.parse('0.001');
      expect(toSignedQuantityChange(q4, AdjustmentDirection.decrease), '-0.001');
    });

    test('toSignedDisplayChange formats + for increase and - for decrease', () {
      final q1 = Decimal.parse('0.5');
      expect(toSignedDisplayChange(q1, AdjustmentDirection.increase), '+0.500');
      expect(toSignedDisplayChange(q1, AdjustmentDirection.decrease), '-0.500');
    });
  });

  group('Preview Math Tests with Decimal Precision', () {
    test('Live preview format: Current X -> New Y on Increase', () {
      final current = Decimal.parse('10.000');
      final change = Decimal.parse('2.500');

      final newBal = computeNewBalance(
        current: current,
        quantity: change,
        direction: AdjustmentDirection.increase,
      );
      expect(newBal, Decimal.parse('12.500'));

      final preview = formatLivePreview(
        current: current,
        quantity: change,
        direction: AdjustmentDirection.increase,
      );
      expect(preview, 'Current 10.000 -> New 12.500');
    });

    test('Live preview format: Current X -> New Y on Decrease', () {
      final current = Decimal.parse('10.000');
      final change = Decimal.parse('3.250');

      final newBal = computeNewBalance(
        current: current,
        quantity: change,
        direction: AdjustmentDirection.decrease,
      );
      expect(newBal, Decimal.parse('6.750'));

      final preview = formatLivePreview(
        current: current,
        quantity: change,
        direction: AdjustmentDirection.decrease,
      );
      expect(preview, 'Current 10.000 -> New 6.750');
    });

    test('Decimal math preserves exact decimal precision without floating point errors', () {
      final current = Decimal.parse('0.100');
      final change = Decimal.parse('0.050');

      final newBal = computeNewBalance(
        current: current,
        quantity: change,
        direction: AdjustmentDirection.decrease,
      );
      expect(newBal.toString(), '0.05');
      expect(formatDecimal3(newBal), '0.050');
    });

    test('Preview math when quantity is empty or null keeps current balance', () {
      final current = Decimal.parse('10.000');
      final preview = formatLivePreview(
        current: current,
        quantity: null,
        direction: AdjustmentDirection.increase,
      );
      expect(preview, 'Current 10.000 -> New 10.000');
    });

    test('Preview math reaching zero exactly', () {
      final current = Decimal.parse('5.000');
      final change = Decimal.parse('5.000');

      final preview = formatLivePreview(
        current: current,
        quantity: change,
        direction: AdjustmentDirection.decrease,
      );
      expect(preview, 'Current 5.000 -> New 0.000');
    });
  });

  group('Below-Zero Blocking & Validation Tests', () {
    test('isBelowZero returns true when decrease exceeds current balance', () {
      final current = Decimal.parse('10.000');
      final change = Decimal.parse('10.001');

      expect(
        isBelowZero(current: current, quantity: change, direction: AdjustmentDirection.decrease),
        isTrue,
      );
    });

    test('isBelowZero returns false when decrease equals current balance exactly', () {
      final current = Decimal.parse('10.000');
      final change = Decimal.parse('10.000');

      expect(
        isBelowZero(current: current, quantity: change, direction: AdjustmentDirection.decrease),
        isFalse,
      );
    });

    test('isBelowZero returns false when decrease is less than current balance', () {
      final current = Decimal.parse('10.000');
      final change = Decimal.parse('9.999');

      expect(
        isBelowZero(current: current, quantity: change, direction: AdjustmentDirection.decrease),
        isFalse,
      );
    });

    test('isBelowZero returns false for increase even from zero', () {
      final current = Decimal.parse('0.000');
      final change = Decimal.parse('1.000');

      expect(
        isBelowZero(current: current, quantity: change, direction: AdjustmentDirection.increase),
        isFalse,
      );
    });

    test('AdjustmentController blocks submit when decrease goes below zero', () {
      final controller = AdjustmentController(
        adjustmentRepository: FakeAdjustmentRepository(),
        availabilityRepository: FakeAvailabilityRepository(),
        stockRepository: FakeStockRepository(),
      );

      controller.selectedWarehouse.value = const Warehouse(id: 1, name: 'Main', location: 'L1', isActive: true);
      controller.selectedProduct.value = const StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main',
        productId: 2,
        sku: 'SKU-01',
        productName: 'Product 1',
        unit: 'tonne',
        unitPrice: '100.00',
        availableQuantity: '10.000',
        availabilityStatus: 'in_stock',
      );

      controller.setDirection(AdjustmentDirection.decrease);
      controller.quantityController.text = '10.001';
      controller.reasonController.text = 'Physical count audit';

      expect(controller.isBelowZeroBalance, isTrue);
      expect(controller.canSubmit, isFalse);

      // Change quantity to exactly 10.000 (reaches zero)
      controller.quantityController.text = '10.000';
      expect(controller.isBelowZeroBalance, isFalse);
      expect(controller.canSubmit, isTrue);
    });

    test('AdjustmentController blocks submit when quantity is 0 or invalid', () {
      final controller = AdjustmentController(
        adjustmentRepository: FakeAdjustmentRepository(),
        availabilityRepository: FakeAvailabilityRepository(),
        stockRepository: FakeStockRepository(),
      );

      controller.selectedWarehouse.value = const Warehouse(id: 1, name: 'Main', location: 'L1', isActive: true);
      controller.selectedProduct.value = const StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main',
        productId: 2,
        sku: 'SKU-01',
        productName: 'Product 1',
        unit: 'tonne',
        unitPrice: '100.00',
        availableQuantity: '10.000',
        availabilityStatus: 'in_stock',
      );
      controller.reasonController.text = 'Stock correction';

      // Empty quantity
      controller.quantityController.text = '';
      expect(controller.canSubmit, isFalse);

      // Zero quantity
      controller.quantityController.text = '0';
      expect(controller.canSubmit, isFalse);

      controller.quantityController.text = '0.000';
      expect(controller.canSubmit, isFalse);

      // Negative entered in text box (should be rejected as positive quantity required)
      controller.quantityController.text = '-1.000';
      expect(controller.canSubmit, isFalse);

      // More than 3 decimal places
      controller.quantityController.text = '1.2345';
      expect(controller.canSubmit, isFalse);

      // Valid quantity
      controller.quantityController.text = '1.000';
      expect(controller.canSubmit, isTrue);
    });

    test('AdjustmentController blocks submit when reason is shorter than 3 characters', () {
      final controller = AdjustmentController(
        adjustmentRepository: FakeAdjustmentRepository(),
        availabilityRepository: FakeAvailabilityRepository(),
        stockRepository: FakeStockRepository(),
      );

      controller.selectedWarehouse.value = const Warehouse(id: 1, name: 'Main', location: 'L1', isActive: true);
      controller.selectedProduct.value = const StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main',
        productId: 2,
        sku: 'SKU-01',
        productName: 'Product 1',
        unit: 'tonne',
        unitPrice: '100.00',
        availableQuantity: '10.000',
        availabilityStatus: 'in_stock',
      );
      controller.quantityController.text = '1.000';

      controller.reasonController.text = '';
      expect(controller.canSubmit, isFalse);

      controller.reasonController.text = 'a';
      expect(controller.canSubmit, isFalse);

      controller.reasonController.text = 'ab';
      expect(controller.canSubmit, isFalse);

      controller.reasonController.text = '   ';
      expect(controller.canSubmit, isFalse);

      controller.reasonController.text = 'abc';
      expect(controller.canSubmit, isTrue);
    });
  });

  group('Payload Shape Tests with Dio HttpClientAdapter', () {
    test('createAdjustment sends exact JSON payload shape with amounts as strings for decrease', () async {
      final fakeAdapter = FakeAdjustmentHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = fakeAdapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = AdjustmentRepository(apiClient: apiClient);

      final result = await repo.createAdjustment(
        warehouseId: 1,
        productId: 2,
        quantityChange: '-0.500',
        reason: 'Cycle count correction',
      );

      expect(fakeAdapter.capturedOptions, isNotNull);
      expect(fakeAdapter.capturedOptions!.path, '/stock/adjustments');
      expect(fakeAdapter.capturedOptions!.method, 'POST');

      expect(fakeAdapter.capturedData, isNotNull);
      expect(fakeAdapter.capturedData, {
        'warehouse_id': 1,
        'product_id': 2,
        'quantity_change': '-0.500',
        'reason': 'Cycle count correction',
      });

      // Assert types: warehouse_id is int, product_id is int, quantity_change is string, reason is string
      expect(fakeAdapter.capturedData['warehouse_id'], isA<int>());
      expect(fakeAdapter.capturedData['product_id'], isA<int>());
      expect(fakeAdapter.capturedData['quantity_change'], isA<String>());
      expect(fakeAdapter.capturedData['reason'], isA<String>());

      expect(result.balance, '239.500');
      expect(result.movement, isNotNull);
      expect(result.movement!.quantityChange, '-0.500');
    });

    test('createAdjustment sends exact JSON payload shape for increase', () async {
      final fakeAdapter = FakeAdjustmentHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = fakeAdapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = AdjustmentRepository(apiClient: apiClient);

      await repo.createAdjustment(
        warehouseId: 3,
        productId: 4,
        quantityChange: '1.250',
        reason: 'Found extra inventory during audit',
      );

      expect(fakeAdapter.capturedData, {
        'warehouse_id': 3,
        'product_id': 4,
        'quantity_change': '1.250',
        'reason': 'Found extra inventory during audit',
      });
      expect(fakeAdapter.capturedData['quantity_change'], isA<String>());
    });
  });

  group('409 Error Handling with Fake Repository', () {
    test('409 error retains entered values and captures backend error message in controller', () async {
      final fakeRepo = FakeAdjustmentRepository()..shouldThrow409 = true;
      final controller = AdjustmentController(
        adjustmentRepository: fakeRepo,
        availabilityRepository: FakeAvailabilityRepository(),
        stockRepository: FakeStockRepository(),
      );

      controller.selectedWarehouse.value = const Warehouse(id: 1, name: 'Main', location: 'L1', isActive: true);
      controller.selectedProduct.value = const StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main',
        productId: 2,
        sku: 'SKU-01',
        productName: 'Steel Rod 12mm',
        unit: 'tonne',
        unitPrice: '100.00',
        availableQuantity: '10.000',
        availabilityStatus: 'in_stock',
      );
      controller.setDirection(AdjustmentDirection.decrease);
      controller.quantityController.text = '5.000';
      controller.reasonController.text = 'Audit discrepancy';

      final result = await controller.submitAdjustment();

      // Submit failed, returns null
      expect(result, isNull);

      // Captured exact 409 backend message
      expect(controller.errorMessage.value, 'Stock adjustment would result in negative stock balance');
      expect(controller.lastApiException.value?.statusCode, 409);
      expect(controller.isSubmitting.value, isFalse);

      // Entered values are PRESERVED!
      expect(controller.selectedWarehouse.value?.id, 1);
      expect(controller.selectedProduct.value?.productId, 2);
      expect(controller.direction.value, AdjustmentDirection.decrease);
      expect(controller.quantityController.text, '5.000');
      expect(controller.reasonController.text, 'Audit discrepancy');
    });

    testWidgets('AdjustStockSheet stays open on 409 error with entered values and uses DialogTitleRow', (tester) async {
      final fakeRepo = FakeAdjustmentRepository()..shouldThrow409 = true;
      final controller = AdjustmentController(
        adjustmentRepository: fakeRepo,
        availabilityRepository: FakeAvailabilityRepository(),
        stockRepository: FakeStockRepository(),
      );

      final warehouses = [
        const Warehouse(id: 1, name: 'Main WH', location: 'Dhaka', isActive: true),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdjustStockSheet(
              warehouses: warehouses,
              controller: controller,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select warehouse
      controller.selectedWarehouse.value = warehouses.first;
      // Select product
      controller.selectProduct(const StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main WH',
        productId: 2,
        sku: 'STEEL-01',
        productName: 'Steel Rod 12mm',
        unit: 'tonne',
        unitPrice: '85000.00',
        availableQuantity: '10.000',
        availabilityStatus: 'in_stock',
      ));
      controller.setDirection(AdjustmentDirection.decrease);
      controller.quantityController.text = '2.000';
      controller.reasonController.text = 'Physical count correction';
      await tester.pumpAndSettle();

      // Tap submit button
      final submitButtonFinder = find.widgetWithText(FilledButton, 'Submit Adjustment');
      expect(submitButtonFinder, findsOneWidget);
      await tester.ensureVisible(submitButtonFinder);
      await tester.tap(submitButtonFinder);
      await tester.pumpAndSettle();

      // Confirmation dialog opens with DialogTitleRow
      final dialogFinder = find.byType(AlertDialog);
      expect(find.byType(DialogTitleRow), findsOneWidget);
      expect(find.descendant(of: dialogFinder, matching: find.text('Confirm Stock Adjustment')), findsOneWidget);
      expect(find.descendant(of: dialogFinder, matching: find.text('Main WH')), findsOneWidget);
      expect(find.descendant(of: dialogFinder, matching: find.text('Steel Rod 12mm')), findsOneWidget);
      expect(find.descendant(of: dialogFinder, matching: find.text('-2.000')), findsOneWidget);
      expect(find.descendant(of: dialogFinder, matching: find.text('Physical count correction')), findsOneWidget);

      // Confirm in dialog
      final confirmBtn = find.widgetWithText(FilledButton, 'Confirm');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Error alert dialog appears with DialogTitleRow
      final errorDialogFinder = find.byType(AlertDialog);
      expect(find.byType(DialogTitleRow), findsOneWidget);
      expect(find.descendant(of: errorDialogFinder, matching: find.text('Adjustment Failed')), findsOneWidget);
      expect(find.descendant(of: errorDialogFinder, matching: find.text('Stock adjustment would result in negative stock balance')), findsOneWidget);

      // Dismiss error dialog
      await tester.tap(find.widgetWithText(FilledButton, 'OK'));
      await tester.pumpAndSettle();

      // Sheet is STILL OPEN and entered values remain!
      expect(find.text('Adjust Stock'), findsOneWidget);
      expect(find.text('Steel Rod 12mm'), findsOneWidget);
      expect(find.text('Physical count correction'), findsOneWidget);
      expect(controller.quantityController.text, '2.000');
      expect(controller.reasonController.text, 'Physical count correction');
    });
  });

  group('Role Gating Tests for Adjust Stock Action', () {
    test('Permissions.canAdjustStock allows only warehouse_officer and admin', () {
      expect(Permissions.canAdjustStock(AppRole.warehouse_officer), isTrue);
      expect(Permissions.canAdjustStock(AppRole.admin), isTrue);
      expect(Permissions.canAdjustStock(AppRole.manager), isFalse);
      expect(Permissions.canAdjustStock(AppRole.sales_officer), isFalse);
      expect(Permissions.canAdjustStock(AppRole.employee), isFalse);
      expect(Permissions.canAdjustStock(AppRole.hr_officer), isFalse);
      expect(Permissions.canAdjustStock(AppRole.transporter), isFalse);
    });

    testWidgets('StockView displays "Adjust stock" action for warehouse_officer', (tester) async {
      final authController = AuthController();
      authController.currentUser.value = const User(
        id: '1',
        name: 'Warehouse User',
        email: 'wh@example.com',
        role: AppRole.warehouse_officer,
      );
      Get.put<AuthController>(authController);

      final stockController = StockController(repository: FakeStockRepository());
      Get.put<StockController>(stockController);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: StockView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Adjust stock'), findsOneWidget);
      expect(find.byKey(const Key('adjust_stock_action')), findsOneWidget);
    });

    testWidgets('StockView displays "Adjust stock" action for admin', (tester) async {
      final authController = AuthController();
      authController.currentUser.value = const User(
        id: '2',
        name: 'Admin User',
        email: 'admin@example.com',
        role: AppRole.admin,
      );
      Get.put<AuthController>(authController);

      final stockController = StockController(repository: FakeStockRepository());
      Get.put<StockController>(stockController);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: StockView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Adjust stock'), findsOneWidget);
      expect(find.byKey(const Key('adjust_stock_action')), findsOneWidget);
    });

    testWidgets('StockView hides "Adjust stock" action for manager', (tester) async {
      final authController = AuthController();
      authController.currentUser.value = const User(
        id: '3',
        name: 'Manager User',
        email: 'mgr@example.com',
        role: AppRole.manager,
      );
      Get.put<AuthController>(authController);

      final stockController = StockController(repository: FakeStockRepository());
      Get.put<StockController>(stockController);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: StockView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Adjust stock'), findsNothing);
      expect(find.byKey(const Key('adjust_stock_action')), findsNothing);
    });

    testWidgets('StockView hides "Adjust stock" action for sales_officer', (tester) async {
      final authController = AuthController();
      authController.currentUser.value = const User(
        id: '4',
        name: 'Sales User',
        email: 'sales@example.com',
        role: AppRole.sales_officer,
      );
      Get.put<AuthController>(authController);

      final stockController = StockController(repository: FakeStockRepository());
      Get.put<StockController>(stockController);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: StockView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Adjust stock'), findsNothing);
      expect(find.byKey(const Key('adjust_stock_action')), findsNothing);
    });
  });
}
