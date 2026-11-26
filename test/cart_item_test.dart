import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_manager/features/models.dart';

void main() {
  final product = Product(
      id: 1,
      categoryId: 1,
      name: 'Test',
      description: '',
      price: 12000,
      isPizza: true,
      available: true,
      createdAt: DateTime(2026));
  test('calculates a sized pizza with supplements', () {
    final item = CartItem(
        product: product,
        size: const ProductSize(id: 1, productId: 1, name: 'L', price: 20000),
        supplements: const [Supplement(id: 1, name: 'Fromage', price: 2000)],
        quantity: 2);
    expect(item.unitPrice, 22000);
    expect(item.total, 44000);
  });
  test('uses product price when no size is selected', () {
    expect(CartItem(product: product, supplements: []).total, 12000);
  });
}
