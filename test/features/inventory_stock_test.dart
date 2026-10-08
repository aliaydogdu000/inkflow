// Stock counts on inventory: the low/out rule, the card's -/+ buttons, the
// "running low" filter, and adding a supply without lot or expiry.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/data/models/inventory_model.dart';
import 'package:inkflow/data/repositories/inventory_repository.dart';
import 'package:inkflow/features/inventory/bloc/inventory_bloc.dart';
import 'package:inkflow/features/inventory/views/inventory_screen.dart';

import '../helpers/test_harness.dart';

class _Inventory extends InventoryRepository {
  _Inventory(this.items) : super(client: stubSupabaseClient());

  List<InventoryModel> items;
  final List<(String, int)> quantities = [];
  final List<InventoryModel> added = [];

  @override
  Future<List<InventoryModel>> fetchInventory({bool onlyActive = true}) async =>
      List.of(items);

  @override
  Future<void> setQuantity(String id, int quantity) async =>
      quantities.add((id, quantity));

  @override
  Future<InventoryModel> addInventoryItem(InventoryModel item) async {
    added.add(item);
    items = [...items, item];
    return item;
  }
}

final _items = [
  InventoryModel(
    id: 'i1',
    itemName: 'Lining Black',
    brand: 'Dynamic',
    lotNumber: 'L-77',
    expirationDate: DateTime.now().add(const Duration(days: 400)),
    quantity: 4,
    minQuantity: 2,
  ),
  const InventoryModel(
    id: 's1',
    itemName: 'Kartuş 3RL',
    category: InventoryCategory.supply,
    quantity: 2,
    minQuantity: 5,
  ),
  const InventoryModel(
    id: 's2',
    itemName: 'Nitril eldiven',
    category: InventoryCategory.supply,
    quantity: 0,
  ),
];

Widget _wrap(_Inventory repo) => BlocProvider(
      create: (_) => InventoryBloc(inventoryRepository: repo),
      child: wrapWithApp(const InventoryScreen()),
    );

void main() {
  group('stock status', () {
    test('untracked, ok, low at the minimum, out at zero', () {
      expect(const InventoryModel(itemName: 'x').stockStatus, isNull);
      expect(const InventoryModel(itemName: 'x', quantity: 5, minQuantity: 2).stockStatus,
          StockStatus.ok);
      expect(const InventoryModel(itemName: 'x', quantity: 2, minQuantity: 2).stockStatus,
          StockStatus.low);
      expect(const InventoryModel(itemName: 'x', quantity: 0).stockStatus, StockStatus.out);
      expect(const InventoryModel(itemName: 'x', quantity: 3).stockStatus, StockStatus.ok);
    });

    test('category and counts round-trip; unknown category reads as ink', () {
      final json = _items[1].toJson();
      expect(json['category'], 'supply');
      expect(json['quantity'], 2);
      expect(json['min_quantity'], 5);
      expect(InventoryModel.fromJson({'item_name': 'x', 'category': 'paint'}).category,
          InventoryCategory.ink);
    });
  });

  testWidgets('shows stock and filters what is running low', (tester) async {
    await tester.pumpWidget(_wrap(_Inventory(List.of(_items))));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    expect(find.text('Azaldı'), findsOneWidget);
    expect(find.text('Tükendi'), findsOneWidget);

    await tester.tap(find.text('Azalan (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Lining Black'), findsNothing);
    expect(find.text('Kartuş 3RL'), findsOneWidget);
    expect(find.text('Nitril eldiven'), findsOneWidget);

    await tester.tap(find.text('Mürekkep'));
    await tester.pumpAndSettle();
    expect(find.text('Lining Black'), findsOneWidget);
    expect(find.text('Kartuş 3RL'), findsNothing);
  });

  testWidgets('-/+ change the count in place and never go below zero',
      (tester) async {
    final repo = _Inventory(List.of(_items));
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    final ink = find.ancestor(of: find.text('Lining Black'), matching: find.byType(Card));
    await tester.tap(find.descendant(of: ink, matching: find.byIcon(Icons.add)));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: ink, matching: find.byIcon(Icons.add)));
    await tester.pumpAndSettle();
    expect(repo.quantities, [('i1', 5), ('i1', 6)]);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // The empty glove box: minus is disabled.
    final gloves = find.ancestor(of: find.text('Nitril eldiven'), matching: find.byType(Card));
    final minus = tester.widget<IconButton>(find.descendant(
        of: gloves, matching: find.widgetWithIcon(IconButton, Icons.remove)));
    expect(minus.onPressed, isNull);
  });

  testWidgets('a supply saves without lot or expiry', (tester) async {
    final repo = _Inventory([]);
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sarf malzeme').last);
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'Folyo'); // item name
    await tester.enterText(find.widgetWithText(TextFormField, 'Adet'), '10');
    await tester.enterText(find.widgetWithText(TextFormField, 'Uyarı adedi'), '3');
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    final saved = repo.added.single;
    expect(saved.category, InventoryCategory.supply);
    expect(saved.lotNumber, isNull);
    expect(saved.expirationDate, isNull);
    expect(saved.hexColor, isNull);
    expect(saved.quantity, 10);
    expect(saved.minQuantity, 3);
  });

  testWidgets('an ink still needs lot and expiry', (tester) async {
    final repo = _Inventory([]);
    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Dynamic');
    await tester.enterText(fields.at(1), 'Black');
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    expect(repo.added, isEmpty);
  });
}
