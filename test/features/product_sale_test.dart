// Over-the-counter sales: the sale is a payment row with the product on
// it; the form computes the total and picks up the retail price.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkflow/core/enums/app_currency.dart';
import 'package:inkflow/data/models/inventory_model.dart';
import 'package:inkflow/data/models/payment_model.dart';
import 'package:inkflow/data/models/studio_model.dart';
import 'package:inkflow/data/repositories/inventory_repository.dart';
import 'package:inkflow/data/repositories/payment_repository.dart';
import 'package:inkflow/data/repositories/studio_repository.dart';
import 'package:inkflow/features/finance/bloc/payment_bloc.dart';
import 'package:inkflow/features/finance/views/product_sale_sheet.dart';
import 'package:inkflow/features/inventory/bloc/inventory_bloc.dart';
import 'package:inkflow/features/settings/bloc/studio_bloc.dart';
import 'package:inkflow/features/settings/bloc/location_cubit.dart';

import '../helpers/test_harness.dart';

class _Studio extends StudioRepository {
  _Studio() : super(client: stubSupabaseClient());
  @override
  Future<StudioModel> fetchMyStudio() async => const StudioModel(
      id: 'st', name: 'S', currency: AppCurrency.tryLira, slug: 's');
}

class _Inventory extends InventoryRepository {
  _Inventory(this.items) : super(client: stubSupabaseClient());
  final List<InventoryModel> items;
  int loads = 0;
  @override
  Future<List<InventoryModel>> fetchInventory({bool onlyActive = true}) async {
    loads++;
    return List.of(items);
  }
}

class _Payments extends PaymentRepository {
  _Payments() : super(client: stubSupabaseClient());
  final List<PaymentModel> saved = [];
  @override
  Future<List<PaymentModel>> addPayments(List<PaymentModel> payments) async {
    saved.addAll(payments);
    return payments;
  }

  @override
  Future<List<PaymentModel>> fetchPayments(DateTime s, DateTime e) async => saved;
}

const _cream = InventoryModel(
  id: 'p1',
  itemName: 'Bakım kremi',
  category: InventoryCategory.product,
  salePrice: 250,
  quantity: 12,
);

Widget _wrap(_Inventory inv, _Payments pay, {InventoryModel? preselect}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider(lazy: false, create: (_) => StudioBloc(repository: _Studio())..add(LoadStudio())),
      BlocProvider(
          lazy: false,
          create: (_) => InventoryBloc(inventoryRepository: inv)..add(const LoadInventory())),
      BlocProvider(create: (_) => PaymentBloc(paymentRepository: pay)),
      BlocProvider(create: (_) => LocationCubit(repository: FakeLocationRepository())),
    ],
    child: wrapWithApp(Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: ElevatedButton(
            onPressed: () => showProductSaleSheet(context, product: preselect),
            child: const Text('open'),
          ),
        ),
      ),
    )),
  );
}

void main() {
  test('a sale round-trips and never has an appointment', () {
    const sale = PaymentModel(amount: 500, productId: 'p1', productName: 'Krem', quantity: 2);
    expect(sale.isProductSale, isTrue);
    final json = sale.toJson();
    expect(json['product_name'], 'Krem');
    expect(json['quantity'], 2);
    expect(json.containsKey('appointment_id'), isFalse);
    expect(PaymentModel.fromJson({...json, 'amount': 500}).productId, 'p1');
    expect(const PaymentModel(amount: 1).isProductSale, isFalse);
  });

  testWidgets('sells two of a preselected product at its price', (tester) async {
    final inv = _Inventory([_cream]);
    final pay = _Payments();
    await tester.pumpWidget(_wrap(inv, pay, preselect: _cream));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expectNoOverflow(tester);

    expect(find.text('250'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.textContaining('500,00'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    final s = pay.saved.single;
    expect(s.amount, 500);
    expect(s.productId, 'p1');
    expect(s.productName, 'Bakım kremi');
    expect(s.quantity, 2);
    expect(s.paymentMethod, 'cash');
    expect(s.appointmentId, isNull);
    expect(inv.loads, greaterThanOrEqualTo(2), reason: 'stock reloaded after the sale');
  });

  testWidgets('without retail items the name is typed', (tester) async {
    final pay = _Payments();
    await tester.pumpWidget(_wrap(_Inventory([]), pay));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Ürün adı'), 'Film');
    await tester.enterText(find.widgetWithText(TextFormField, 'Birim fiyat'), '75,5');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(pay.saved.single.productName, 'Film');
    expect(pay.saved.single.productId, isNull);
    expect(pay.saved.single.amount, 75.5);
  });

  testWidgets('no price, no sale', (tester) async {
    final pay = _Payments();
    await tester.pumpWidget(_wrap(_Inventory([]), pay));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Ürün adı'), 'Film');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(pay.saved, isEmpty);
  });
}
