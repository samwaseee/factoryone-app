import 'dart:convert';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/core/widgets/search_field.dart';
import 'package:factoryone/features/collections/controllers/collections_controller.dart';
import 'package:factoryone/features/collections/repositories/collection_repository.dart';
import 'package:factoryone/features/collections/views/collections_view.dart';

class _FakeCollectionAdapter implements HttpClientAdapter {
  Map<String, dynamic>? lastQuery;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastQuery = options.queryParameters;

    final responseBody = jsonEncode({
      'success': true,
      'data': {
        'items': [],
        'page': 1,
        'limit': 20,
        'total': 0,
      }
    });

    return ResponseBody.fromString(
      responseBody,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUp(() {
    Get.reset();
  });

  group('Collections Filter UX Tests', () {
    testWidgets('SearchField debounces text changes by 400ms', (tester) async {
      String searchedQuery = '';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SearchField(
              hintText: 'Search test',
              onChanged: (val) => searchedQuery = val,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'ABC');
      await tester.pump(const Duration(milliseconds: 200));

      // After 200ms, debounce should not have fired yet
      expect(searchedQuery, '');

      // Advance time past 400ms
      await tester.pump(const Duration(milliseconds: 250));
      expect(searchedQuery, 'ABC');
    });

    testWidgets('Collections filter sheet quick chips (Today, This week, This month) set dates correctly', (tester) async {
      final adapter = _FakeCollectionAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = CollectionRepository(apiClient: apiClient);

      final controller = CollectionsController(repository: repo);
      Get.put<CollectionsController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: CollectionsView(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap filter icon
      await tester.tap(find.byIcon(Icons.filter_list_rounded));
      await tester.pumpAndSettle();

      // Tap Today chip
      expect(find.text('Today'), findsOneWidget);
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // Tap Apply
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(controller.filterFrom.value, todayStr);
      expect(controller.filterTo.value, todayStr);
      expect(adapter.lastQuery?['from'], formatFromQueryDate(todayStr));
      expect(adapter.lastQuery?['to'], formatToQueryDate(todayStr));
    });

    testWidgets('Collections filter customer picker shows customer name and sets customer_id', (tester) async {
      final adapter = _FakeCollectionAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = CollectionRepository(apiClient: apiClient);

      final controller = CollectionsController(repository: repo);
      Get.put<CollectionsController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: CollectionsView(),
        ),
      );
      await tester.pumpAndSettle();

      // Open filter sheet
      await tester.tap(find.byIcon(Icons.filter_list_rounded));
      await tester.pumpAndSettle();

      // Select Customer button shows All Customers by default
      expect(find.text('All Customers'), findsOneWidget);

      // Programmatically set customer filter
      controller.setFilters(customerId: 42, customerName: 'Acme Steel Corp');
      await tester.pumpAndSettle();

      expect(controller.filterCustomerId.value, 42);
      expect(controller.filterCustomerName.value, 'Acme Steel Corp');
      expect(adapter.lastQuery?['customer_id'], 42);

      // Verify active filter indicator displays customer name, NOT ID
      expect(find.text('Filter: Acme Steel Corp'), findsOneWidget);
      expect(find.text('42'), findsNothing);
    });
  });
}
