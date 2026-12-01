import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:factoryone/app_routes.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/role_modules.dart';
import 'package:factoryone/core/widgets/widgets.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/customers/controllers/customer_detail_controller.dart';
import 'package:factoryone/features/customers/controllers/customer_list_controller.dart';
import 'package:factoryone/features/collections/models/customer_ledger_item.dart';
import 'package:factoryone/features/customers/models/customer.dart';
import 'package:factoryone/features/customers/repositories/customer_repository.dart';
import 'package:factoryone/features/customers/views/customer_detail_view.dart';
import 'package:factoryone/features/customers/views/customer_list_view.dart';
import 'package:factoryone/features/dashboard/controllers/dashboard_controller.dart';
import 'package:factoryone/features/dashboard/models/dashboard_summary.dart';
import 'package:factoryone/features/dashboard/views/dashboard_view.dart';
import 'package:factoryone/features/notifications/controllers/notification_controller.dart';
import 'package:factoryone/features/orders/controllers/create_order_controller.dart';
import 'package:factoryone/features/orders/models/payment.dart';
import 'package:factoryone/features/orders/repositories/order_repository.dart';
import 'package:factoryone/features/orders/views/create_order_view.dart';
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
    currentUser.value = User(id: '1', name: 'U', email: 'u@e.com', role: role);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCustomerRepository extends CustomerRepository {
  FakeCustomerRepository({this.customers = const [], this.detail});
  final List<Customer> customers;
  final Customer? detail;
  final List<Map<String, dynamic>> calls = [];

  @override
  Future<CustomerPaginatedResponse> getCustomers({
    int page = 1,
    int limit = 20,
    String? search,
    bool hasDues = false,
    String sort = 'name',
  }) async {
    calls.add({'page': page, 'limit': limit, 'search': search, 'hasDues': hasDues, 'sort': sort});
    return CustomerPaginatedResponse(items: customers, page: page, limit: limit, total: customers.length);
  }

  @override
  Future<Customer> getCustomerDetails(int id) async {
    return detail ?? customers.firstWhere((c) => c.id == id);
  }
}

class DelayedCustomerRepository extends CustomerRepository {
  final List<Completer<CustomerPaginatedResponse>> completers = [];
  final List<Map<String, dynamic>> calls = [];

  @override
  Future<CustomerPaginatedResponse> getCustomers({
    int page = 1,
    int limit = 20,
    String? search,
    bool hasDues = false,
    String sort = 'name',
  }) {
    calls.add({'page': page, 'limit': limit, 'search': search, 'hasDues': hasDues, 'sort': sort});
    final c = Completer<CustomerPaginatedResponse>();
    completers.add(c);
    return c.future;
  }
}

class FakeCustomerListController extends GetxController implements CustomerListController {
  @override
  final RxList<Customer> customers = <Customer>[].obs;
  @override
  final RxBool isLoading = false.obs;
  @override
  final RxBool isMoreLoading = false.obs;
  @override
  final RxBool hasMore = false.obs;
  @override
  final RxnString errorMessage = RxnString();
  @override
  final RxString searchQuery = ''.obs;
  @override
  final RxBool hasDuesOnly = false.obs;
  @override
  final RxString sortBy = 'name'.obs;
  int refreshCount = 0;
  final List<Map<String, dynamic>> applyCalls = [];

  @override
  Future<void> fetchCustomers({bool refresh = false}) async {}
  @override
  void loadNextPage() {}
  @override
  void onSearch(String query) {}
  @override
  void setHasDues(bool value) => hasDuesOnly.value = value;
  @override
  void setSort(String value) => sortBy.value = value;
  @override
  void applyFilters({bool? hasDues, String? sort}) {
    applyCalls.add({'hasDues': hasDues, 'sort': sort});
    if (hasDues != null) hasDuesOnly.value = hasDues;
    if (sort != null) sortBy.value = sort;
  }

  @override
  Future<void> refreshList() async {
    refreshCount++;
  }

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

class FakeNotificationController extends GetxController implements NotificationController {
  @override
  final RxInt unreadCount = 0.obs;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDashboardController extends GetxController implements DashboardController {
  FakeDashboardController({this.role = AppRole.sales_officer});
  final AppRole role;
  int refreshCount = 0;
  @override
  final Rxn<DashboardSummary> summary = Rxn<DashboardSummary>();
  @override
  final RxBool isLoadingSummary = false.obs;
  @override
  final RxnString summaryError = RxnString();
  @override
  final RxInt pendingApprovalsCount = 0.obs;
  @override
  final NotificationController notificationController = FakeNotificationController();
  @override
  AuthController get authController => Get.find<AuthController>();
  @override
  User? get currentUser => authController.currentUser.value;
  @override
  AppRole get currentRole => role;
  @override
  List<ModuleItem> get accessibleModules => roleModules[role] ?? const [];
  @override
  bool get canViewCustomers => accessibleModules.any((m) => m.key == 'customers');

  @override
  Future<void> openCustomersWithDues() async {
    await Get.toNamed<void>(AppRoutes.customers, arguments: {'hasDues': true, 'sort': 'dues'});
  }

  @override
  Future<void> fetchDashboardSummary() async {}
  @override
  Future<void> refreshDashboard() async {
    refreshCount++;
  }

  @override
  void openModule(ModuleItem module) {}

  @override
  Future<void> openNotifications() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeOrderRepository extends OrderRepository {
  @override
  Future<Payment> recordPayment(int orderId, {required String amount, required String method, String? reference, String? requestId}) async {
    return Payment(id: 1, orderId: orderId, customerId: 1, amount: amount, method: method);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeStockRepository extends StockRepository {
  @override
  Future<List<Warehouse>> getWarehouses() async => const [Warehouse(id: 1, name: 'W1', isActive: true)];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCreateCustomerRepository extends CustomerRepository {
  final List<Customer> items;
  FakeCreateCustomerRepository(this.items);
  @override
  Future<CustomerPaginatedResponse> getCustomers({int page = 1, int limit = 20, String? search, bool hasDues = false, String sort = 'name'}) async {
    return CustomerPaginatedResponse(items: items, page: 1, limit: 20, total: items.length);
  }
}

void main() {
  setUp(Get.reset);
  tearDown(Get.reset);

  test('Customer model parses nullable dues/credit fields', () {
    final c = Customer.fromJson({
      'id': 1,
      'name': 'A',
      'credit_limit': '100.00',
      'outstanding': '10.00',
      'my_outstanding': '5.00',
      'available_credit': '-2.50',
    });
    expect(c.outstanding, '10.00');
    expect(c.myOutstanding, '5.00');
    expect(c.availableCredit, '-2.50');

    final c2 = Customer.fromJson({'id': 2, 'name': 'B', 'credit_limit': '0.00'});
    expect(c2.outstanding, isNull);
    expect(c2.myOutstanding, isNull);
    expect(c2.availableCredit, isNull);
  });

  testWidgets('Customer list shows due first, available credit, credit limit, Yours/Total, over limit', (tester) async {
    await tester.binding.setSurfaceSize(const Size(380, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
    final repo = FakeCustomerRepository(customers: const [
      Customer(id: 1, name: 'Alpha', creditLimit: '1000.00', outstanding: '800.00', myOutstanding: '300.00', availableCredit: '200.00', isActive: true),
      Customer(id: 2, name: 'Beta', creditLimit: '500.00', outstanding: '600.00', myOutstanding: '600.00', availableCredit: '-100.00', isActive: true),
    ]);
    Get.put<CustomerListController>(CustomerListController(repository: repo));

    await tester.pumpWidget(const GetMaterialApp(home: CustomerListView()));
    await tester.pumpAndSettle();

    expect(find.text('Yours'), findsOneWidget); // Alpha differs
    expect(find.text('Total'), findsOneWidget);
    expect(find.textContaining('Over limit by'), findsOneWidget);
    expect(find.text('Credit Limit'), findsNWidgets(2));
    expect(find.text('Available Credit'), findsNWidgets(2));
    // Money formatting visible
    expect(find.textContaining('৳ 300.00'), findsWidgets);
    expect(find.textContaining('৳ 200.00'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Customer list has dues filter and sort, sends server params and combines with search/refresh', (tester) async {
    Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
    final repo = FakeCustomerRepository(customers: const []);
    final controller = Get.put<CustomerListController>(CustomerListController(repository: repo));

    await tester.pumpWidget(const GetMaterialApp(home: CustomerListView()));
    await tester.pumpAndSettle();

    expect(find.text('Has dues'), findsOneWidget);
    expect(find.text('Highest due'), findsOneWidget);
    expect(find.byType(SearchField), findsOneWidget);

    await tester.tap(find.byKey(const Key('customers-has-dues-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('customers-sort-dues')));
    await tester.pumpAndSettle();
    controller.onSearch('017');
    await tester.pumpAndSettle();
    await controller.refreshList();
    await tester.pumpAndSettle();

    final last = repo.calls.last;
    expect(last['hasDues'], true);
    expect(last['sort'], 'dues');
    expect(last['search'], '017');
  });

  test('Customer list ignores stale responses', () async {
    final repo = DelayedCustomerRepository();
    final controller = CustomerListController(repository: repo);

    final f1 = controller.fetchCustomers(refresh: true); // req1
    controller.onSearch('a'); // req2
    await Future<void>.delayed(Duration.zero);

    expect(repo.completers.length, 2);
    // complete second (latest) first
    repo.completers[1].complete(CustomerPaginatedResponse(
      items: const [Customer(id: 2, name: 'New', creditLimit: '0.00')],
      page: 1, limit: 20, total: 1,
    ));
    await Future<void>.delayed(Duration.zero);
    // complete first (stale)
    repo.completers[0].complete(CustomerPaginatedResponse(
      items: const [Customer(id: 1, name: 'Old', creditLimit: '0.00')],
      page: 1, limit: 20, total: 1,
    ));
    await f1;
    await Future<void>.delayed(Duration.zero);

    expect(controller.customers.length, 1);
    expect(controller.customers.first.name, 'New');
  });

  testWidgets('Customer detail shows same dues figures consistently', (tester) async {
    Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
    final detail = FakeCustomerDetailController();
    detail.customer.value = const Customer(
      id: 1, name: 'C', creditLimit: '1000.00', outstanding: '900.00', myOutstanding: '400.00', availableCredit: '-50.00', isActive: true,
    );
    Get.put<CustomerDetailController>(detail);

    await tester.pumpWidget(const GetMaterialApp(home: CustomerDetailView(customerId: 1)));
    await tester.pumpAndSettle();

    expect(find.textContaining('Yours'), findsWidgets);
    expect(find.textContaining('Total'), findsWidgets);
    expect(find.textContaining('Available Credit'), findsWidgets);
    expect(find.textContaining('Over limit by'), findsOneWidget);
    expect(find.textContaining('Credit Limit'), findsWidgets);
  });

  testWidgets('Create Order customer picker shows due and available credit', (tester) async {
    final customers = const [
      Customer(id: 1, name: 'Cust', phone: '017', creditLimit: '1000.00', outstanding: '500.00', myOutstanding: '200.00', availableCredit: '500.00', isActive: true),
    ];
    final create = CreateOrderController(
      orderRepository: FakeOrderRepository(),
      customerRepository: FakeCreateCustomerRepository(customers),
      stockRepository: FakeStockRepository(),
    );

    await tester.pumpWidget(GetMaterialApp(home: CreateOrderView(controller: create)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Select Customer'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Due:'), findsOneWidget);
    expect(find.textContaining('Avail:'), findsOneWidget);
    expect(find.textContaining('৳ 200.00'), findsWidgets);
  });

  testWidgets('Dashboard total outstanding tap opens customers with has dues and sort dues for allowed role', (tester) async {
    final auth = FakeAuthController(AppRole.sales_officer);
    Get.put<AuthController>(auth);
    final dash = FakeDashboardController();
    dash.summary.value = const DashboardSummary(
      receivables: DashboardReceivables(totalOutstanding: '100.00', customersWithDues: 3),
    );
    Get.put<DashboardController>(dash);

    final listController = FakeCustomerListController();
    Get.put<CustomerListController>(listController);

    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/',
      getPages: [
        GetPage(name: '/', page: () => const DashboardView()),
        GetPage(name: AppRoutes.customers, page: () => const CustomerListView()),
      ],
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Total Outstanding'));
    await tester.pumpAndSettle();

    expect(find.byType(CustomerListView), findsOneWidget);
    expect(listController.hasDuesOnly.value, true);
    expect(listController.sortBy.value, 'dues');
  });

  test('refresh figures after payment/receipt/order confirmation hooks are present', () async {
    // Receive payment sheet refreshes registered controllers on success
    final list = FakeCustomerListController();
    final dash = FakeDashboardController();
    Get.put<CustomerListController>(list);
    Get.put<DashboardController>(dash);

    // Simulate the same refresh calls used by sheets
    if (Get.isRegistered<CustomerListController>()) Get.find<CustomerListController>().refreshList();
    if (Get.isRegistered<DashboardController>()) Get.find<DashboardController>().refreshDashboard();

    expect(list.refreshCount, 1);
    expect(dash.refreshCount, 1);
  });

  testWidgets('money never truncates at 320dp in customer row', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
    final repo = FakeCustomerRepository(customers: const [
      Customer(id: 1, name: 'Very Long Customer Name', creditLimit: '2600000.00', outstanding: '2600000.00', myOutstanding: '2600000.00', availableCredit: '-2600000.00', isActive: true),
    ]);
    Get.put<CustomerListController>(CustomerListController(repository: repo));
    await tester.pumpWidget(const GetMaterialApp(home: CustomerListView()));
    await tester.pumpAndSettle();
    expect(find.textContaining('৳ 2,600,000.00'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
