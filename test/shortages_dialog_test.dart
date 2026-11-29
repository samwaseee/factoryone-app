// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/widgets/shortages_dialog.dart';

void main() {
  group('ShortagesDialog widget and title row overflow tests', () {
    testWidgets('ShortagesDialog passes without exception under constrained 283dp width', (tester) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(411 * 2.625, 900 * 2.625);
      addTearDown(tester.view.reset);

      const shortages = [
        {'product_id': 1, 'product_name': 'TMT Bar 10mm Steel Reinforcement Extra Long Product Name', 'requested': '500.000', 'available': '12.000'},
        {'product_id': 2, 'product_name': 'MS Rod 12mm High Grade Construction Structural Steel', 'requested': '300.000', 'available': '45.000'},
        {'product_id': 3, 'product_name': 'Binding Wire Heavy Duty Galvanized Industrial Coil', 'requested': '100.000', 'available': '10.000'},
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 283,
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (context) => const ShortagesDialog(
                          message: 'Insufficient stock for sales order\n\nNote: The approval request remains pending.',
                          shortages: shortages,
                        ),
                      );
                    },
                    child: const Text('Show Dialog'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Insufficient Stock / Shortages'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('NEGATIVE CONTROL: Old unconstrained Row title produces RenderFlex overflow exception at 283dp width', (tester) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(411 * 2.625, 900 * 2.625);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            textTheme: const TextTheme(
              headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 283,
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (context) => const AlertDialog(
                          title: Row(
                            children: [
                              Icon(Icons.inventory_2_outlined, color: Colors.orange),
                              SizedBox(width: 8),
                              Text('Insufficient Stock / Shortages'),
                            ],
                          ),
                          content: Text('Test content'),
                        ),
                      );
                    },
                    child: const Text('Show Control'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Control'));
      await tester.pumpAndSettle();

      final exception = tester.takeException();
      expect(exception, isNotNull);
      expect(exception, isA<FlutterError>());
    });
  });
}
