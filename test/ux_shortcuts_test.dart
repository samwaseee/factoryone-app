import 'package:decimal/decimal.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/widgets/money_text.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/availability/controllers/availability_controller.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:factoryone/features/availability/views/availability_view.dart';
import 'package:factoryone/features/collections/controllers/collections_controller.dart';
import 'package:factoryone/features/collections/models/customer_ledger_item.dart';
import 'package:factoryone/features/collections/views/collections_view.dart';
import 'package:factoryone/features/customers/controllers/customer_detail_controller.dart';
import 'package:factoryone/features/customers/models/customer.dart';
import 'package:factoryone/features/customers/repositories/customer_repository.dart';
import 'package:factoryone/features/customers/views/customer_detail_view.dart';
import 'package:factoryone/features/orders/controllers/create_order_controller.dart';
import 'package:factoryone/features/orders/controllers/order_list_controller.dart';
import 'package:factoryone/features/orders/models/payment.dart';
import 'package:factoryone/features/orders/models/sales_order.dart';
import 'package:factoryone/features/orders/repositories/order_repository.dart';
import 'package:factoryone/features/orders/views/create_order_view.dart';
import 'package:factoryone/features/orders/views/order_detail_view.dart';
import 'package:factoryone/features/orders/views/order_list_view.dart';
import 'package:factoryone/features/stock/models/warehouse.dart';
import 'package:factoryone/features/stock/repositories/stock_repository.dart';

class FakeAuthController extends GetxController implements AuthController {
  FakeAuthController(this.role);

  final AppRole role;

  @override
  final Rxn<User> currentUser = Rxn<User>();

  @override
  void onInit() {
    super.onInit();
    currentUser.value = User(
      id: '1',
      name: 'Test User',
      email: 'test@example.com',
      role: role,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeOrderListController extends GetxController implements OrderListController {
  @override
  final RxList<SalesOrder> orders = <SalesOrder>[].obs;

  @override
  final RxBool isLoading = false.obs;

  @override
  final RxBool isMoreLoading = false.obs;

  @override
  final RxBool hasMore = false.obs;

  @override
  final RxnString errorMessage = RxnString();

  @override
  final RxString selectedStatus = 'all'.obs;

  @override
  Future<void> refreshList() async {}

  @override
  Future<void> loadNextPage() async {}

  @override
  void filterByStatus(String status) => selectedStatus.value = status;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAvailabilityController extends GetxController implements AvailabilityController {
  @override
  final RxList<StockAvailability> items = <StockAvailability>[].obs;

  @override
  final RxList<Warehouse> warehouses = <Warehouse>[].obs;

  @override
  final Rxn<Warehouse> selectedWarehouse = Rxn<Warehouse>();

  @override
  final RxBool isLoading = false.obs;

  @override
  final RxBool isMoreLoading = false.obs;

  @override
  final RxBool hasMore = false.obs;

  @override
  final RxnString errorMessage = RxnString();

  @override
  Future<void> refreshList() async {}

  @override
  Future<void> loadNextPage() async {}

  @override
  void onSearch(String query) {}

  @override
  void selectWarehouse(Warehouse? warehouse) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCollectionsController extends GetxController implements CollectionsController {
  @override
  final RxList<Payment> payments = <Payment>[].obs;

  @override
  final RxBool isLoading = false.obs;

  @override
  final RxBool isMoreLoading = false.obs;

  @override
  final RxBool hasMore = false.obs;

  @override
  final RxnString errorMessage = RxnString();

  @override
  Future<void> refreshList() async {}

  @override
  Future<void> loadNextPage() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCustomerDetailController extends GetxController implements CustomerDetailController {
  @override
  final Rxn<Customer> customer = Rxn<Customer>();

  @override
  final RxBool isLoading = false.obs;

  @override
  final RxnString errorMessage = RxnString();

  @override
  final RxList<CustomerLedgerItem> ledgerItems = <CustomerLedgerItem>[].obs;

  @override
  final RxBool isLedgerLoading = false.obs;

  @override
  final RxnString ledgerError = RxnString();

  @override
  Future<void> fetchCustomerDetails(int id) async {}

  @override
  Future<void> fetchLedger(int customerId) async {}

  @override
  Future<void> refreshDetails() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeStockRepository extends StockRepository {
  FakeStockRepository(this._warehouses);

  final List<Warehouse> _warehouses;

  @override
  Future<List<Warehouse>> getWarehouses() async => _warehouses;
}

class FakeCustomerRepository extends CustomerRepository {}

class FakeOrderRepository extends OrderRepository {
  @override
  Future<List<StockAvailability>> getAvailability({
    int? warehouseId,
    int? productId,
    String? search,
  }) async {
    return const [];
  }
}

CreateOrderController buildCreateOrderController({
  Customer? initialCustomer,
  Warehouse? initialWarehouse,
  StockAvailability? initialAvailability,
  List<Warehouse>? warehouses,
}) {
  final warehouseList = warehouses ??
      const [
        Warehouse(id: 1, name: 'Main Warehouse', isActive: true),
        Warehouse(id: 2, name: 'Branch Warehouse', isActive: true),
      ];
  return CreateOrderController(
    orderRepository: FakeOrderRepository(),
    customerRepository: FakeCustomerRepository(),
    stockRepository: FakeStockRepository(warehouseList),
    initialCustomer: initialCustomer,
    initialWarehouse: initialWarehouse,
    initialAvailability: initialAvailability,
  );
}

void main() {
  setUp(Get.reset);
  tearDown(Get.reset);

  group('Step 1 UX shortcuts', () {
    testWidgets('customer detail shows New order shortcut for sales officer', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final controller = FakeCustomerDetailController();
      controller.customer.value = const Customer(
        id: 7,
        name: 'Acme Corp',
        creditLimit: '100000.00',
        outstanding: '1500.00',
        isActive: true,
      );
      Get.put<CustomerDetailController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: CustomerDetailView(customerId: 7)),
      );
      await tester.pumpAndSettle();

      expect(find.text('New order'), findsOneWidget);
      expect(find.byIcon(Icons.add_shopping_cart_rounded), findsOneWidget);
    });

    testWidgets('New order from customer detail opens Create Order with that customer selected', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final detailController = FakeCustomerDetailController();
      const customer = Customer(
        id: 7,
        name: 'Acme Corp',
        creditLimit: '100000.00',
        outstanding: '1500.00',
        isActive: true,
      );
      detailController.customer.value = customer;
      Get.put<CustomerDetailController>(detailController);

      await tester.pumpWidget(
        GetMaterialApp(
          home: const CustomerDetailView(customerId: 7),
          getPages: [
            GetPage(
              name: '/create-order',
              page: () => CreateOrderView(
                initialCustomer: customer,
                controller: buildCreateOrderController(initialCustomer: customer),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('customer-detail-new-order')));
      await tester.pumpAndSettle();

      expect(find.byType(CreateOrderView), findsOneWidget);
      expect(find.text('Acme Corp'), findsWidgets);
      expect(find.text('Select Customer'), findsNothing);
      final createState = tester.state(find.byType(CreateOrderView));
      final createController =
          (createState as dynamic).controller as CreateOrderController;
      expect(createController.selectedCustomer.value?.id, 7);
    });

    testWidgets('New order from customer detail does not overflow at 320dp', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final controller = FakeCustomerDetailController();
      controller.customer.value = const Customer(
        id: 7,
        name: 'Acme Corp',
        creditLimit: '100000.00',
        outstanding: '1500.00',
        isActive: true,
      );
      Get.put<CustomerDetailController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: CustomerDetailView(customerId: 7)),
      );
      await tester.pumpAndSettle();

      expect(find.text('New order'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('customer detail hides New order shortcut for warehouse officer', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.warehouse_officer));
      final controller = FakeCustomerDetailController();
      controller.customer.value = const Customer(
        id: 7,
        name: 'Acme Corp',
        creditLimit: '100000.00',
        outstanding: '1500.00',
        isActive: true,
      );
      Get.put<CustomerDetailController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: CustomerDetailView(customerId: 7)),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('New order'), findsNothing);
    });

    testWidgets('availability shows Create order action for sales officer', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final controller = FakeAvailabilityController();
      controller.items.add(const StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main Warehouse',
        productId: 2,
        sku: 'SKU-1',
        productName: 'Widget',
        unit: 'pcs',
        unitPrice: '2600000.00',
        availableQuantity: '10.000',
        availabilityStatus: 'in_stock',
      ));
      Get.put<AvailabilityController>(controller);

      await tester.pumpWidget(const GetMaterialApp(home: AvailabilityView()));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Create order'), findsOneWidget);
    });

    testWidgets('Create order from availability opens with that warehouse and product selected', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final controller = FakeAvailabilityController();
      const availability = StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main Warehouse',
        productId: 2,
        sku: 'SKU-1',
        productName: 'Widget',
        unit: 'pcs',
        unitPrice: '2600000.00',
        availableQuantity: '10.000',
        availabilityStatus: 'in_stock',
      );
      controller.items.add(availability);
      Get.put<AvailabilityController>(controller);

      late CreateOrderController createController;
      await tester.pumpWidget(
        GetMaterialApp(
          home: AvailabilityView(
            createOrderBuilder: (item) {
              createController = buildCreateOrderController(
                initialWarehouse: Warehouse(id: item.warehouseId, name: item.warehouseName),
                initialAvailability: item,
              );
              return CreateOrderView(
                initialWarehouse: Warehouse(id: item.warehouseId, name: item.warehouseName),
                initialAvailability: item,
                controller: createController,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Create order'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateOrderView), findsOneWidget);
      expect(createController.selectedWarehouse.value?.id, 1);
      expect(createController.selectedWarehouse.value?.name, 'Main Warehouse');
      expect(createController.items, isNotEmpty);
      expect(createController.items.first.productId, 2);
      expect(find.text('Widget'), findsWidgets);
    });

    testWidgets('availability hides Create order action for warehouse officer', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.warehouse_officer));
      final controller = FakeAvailabilityController();
      controller.items.add(const StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main Warehouse',
        productId: 2,
        sku: 'SKU-1',
        productName: 'Widget',
        unit: 'pcs',
        unitPrice: '2600000.00',
        availableQuantity: '10.000',
        availabilityStatus: 'in_stock',
      ));
      Get.put<AvailabilityController>(controller);

      await tester.pumpWidget(const GetMaterialApp(home: AvailabilityView()));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Create order'), findsNothing);
    });

    testWidgets('tapping a payment in Collections opens its order', (tester) async {
      final controller = FakeCollectionsController();
      controller.payments.add(const Payment(
        id: 9,
        orderId: 42,
        customerId: 7,
        amount: '100.00',
        method: 'cash',
        orderNo: 'SO-000042',
        customerName: 'Acme Corp',
      ));
      Get.put<CollectionsController>(controller);

      await tester.pumpWidget(
        GetMaterialApp(
          home: const CollectionsView(),
          getPages: [
            GetPage(
              name: '/order-detail',
              page: () => const Scaffold(body: Text('Order Detail')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('SO-000042'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(OrderDetailView), findsOneWidget);
    });

    testWidgets('Create Order still works from order list with nothing preselected', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      Get.put<OrderListController>(FakeOrderListController());

      await tester.pumpWidget(
        GetMaterialApp(
          home: const OrderListView(),
          getPages: [
            GetPage(
              name: '/create-order',
              page: () => CreateOrderView(controller: buildCreateOrderController()),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New Order'), findsOneWidget);
      await tester.tap(find.text('New Order'));
      await tester.pumpAndSettle();

      expect(find.text('Create Sales Order'), findsOneWidget);
      expect(find.text('Select Customer'), findsOneWidget);
    });

    testWidgets('opening for customer A, back, then customer B shows B', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final detailController = FakeCustomerDetailController();
      Get.put<CustomerDetailController>(detailController);

      const customerA = Customer(id: 1, name: 'Customer A', creditLimit: '100.00', isActive: true);
      const customerB = Customer(id: 2, name: 'Customer B', creditLimit: '200.00', isActive: true);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () => Get.to(() => CreateOrderView(
                        initialCustomer: customerA,
                        controller: buildCreateOrderController(initialCustomer: customerA),
                      )),
                  child: const Text('Open A'),
                ),
                ElevatedButton(
                  onPressed: () => Get.to(() => CreateOrderView(
                        initialCustomer: customerB,
                        controller: buildCreateOrderController(initialCustomer: customerB),
                      )),
                  child: const Text('Open B'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open A'));
      await tester.pumpAndSettle();
      expect(find.text('Create Sales Order'), findsOneWidget);
      expect(find.text('Customer A'), findsWidgets);
      expect(find.text('Customer B'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open B'));
      await tester.pumpAndSettle();
      expect(find.text('Create Sales Order'), findsOneWidget);
      expect(find.text('Customer B'), findsWidgets);
      expect(find.text('Customer A'), findsNothing);
    });

    testWidgets('opening from order list afterwards has nothing preselected', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));

      const customerA = Customer(id: 1, name: 'Customer A', creditLimit: '100.00', isActive: true);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () => Get.to(() => CreateOrderView(
                        initialCustomer: customerA,
                        controller: buildCreateOrderController(initialCustomer: customerA),
                      )),
                  child: const Text('Open A'),
                ),
                ElevatedButton(
                  onPressed: () => Get.to(() => CreateOrderView(
                        controller: buildCreateOrderController(),
                      )),
                  child: const Text('Open Plain'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open A'));
      await tester.pumpAndSettle();
      expect(find.text('Customer A'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Plain'));
      await tester.pumpAndSettle();
      expect(find.text('Create Sales Order'), findsOneWidget);
      expect(find.text('Select Customer'), findsOneWidget);
      expect(find.text('Customer A'), findsNothing);
    });

    test('missing preselected warehouse adds no item and shows clear message', () async {
      const missingWarehouse = Warehouse(id: 99, name: 'Missing WH', isActive: true);
      const availability = StockAvailability(
        warehouseId: 99,
        warehouseName: 'Missing WH',
        productId: 2,
        sku: 'SKU-1',
        productName: 'Widget',
        unit: 'pcs',
        unitPrice: '10.00',
        availableQuantity: '5.000',
        availabilityStatus: 'in_stock',
      );

      final controller = buildCreateOrderController(
        initialWarehouse: missingWarehouse,
        initialAvailability: availability,
        warehouses: const [
          Warehouse(id: 1, name: 'Main Warehouse', isActive: true),
        ],
      );

      controller.onInit();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(controller.items, isEmpty);
      expect(controller.selectedWarehouse.value, isNull);
      expect(
        controller.errorMessage.value,
        contains('preselected warehouse is not available'),
      );
    });
  });

  group('Money formatting', () {
    test('formats money with comma grouping and two decimals', () {
      expect(formatMoneyString('2600000'), '৳ 2,600,000.00');
      expect(formatMoneyString('2600000.5'), '৳ 2,600,000.50');
    });

    testWidgets('MoneyText does not overflow at 320dp width', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: MoneyText(amount: '2600000.00', fontSize: 16),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('৳ 2,600,000.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  test('Decimal remains used for arithmetic, not money formatting strings', () {
    final a = Decimal.parse('0.10');
    final b = Decimal.parse('0.20');
    expect((a + b).toString(), '0.3');
  });
}
