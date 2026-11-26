import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/database/app_database.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  AppState(this._database);
  final AppDatabase _database;
  List<Category> categories = [];
  List<Product> products = [];
  List<Supplement> supplements = [];
  List<OrderSummary> orders = [];
  final List<CartItem> cart = [];
  bool loading = true;

  Future<void> initialize() async {
    await refresh();
  }

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    final db = await _database.database;
    categories =
        (await db.query('categories', orderBy: 'name')).map(_category).toList();
    products =
        (await db.query('products', orderBy: 'name')).map(_product).toList();
    supplements = (await db.query('supplements', orderBy: 'name'))
        .map(_supplement)
        .toList();
    orders = (await db.query('orders', orderBy: 'created_at DESC'))
        .map(_order)
        .toList();
    loading = false;
    notifyListeners();
  }

  Category _category(Map<String, Object?> row) => Category(
      id: row['id'] as int,
      name: row['name'] as String,
      color: row['color'] as int);
  Product _product(Map<String, Object?> row) => Product(
      id: row['id'] as int,
      categoryId: row['category_id'] as int,
      name: row['name'] as String,
      description: row['description'] as String,
      price: row['price'] as int,
      isPizza: row['is_pizza'] == 1,
      available: row['available'] == 1,
      createdAt: DateTime.parse(row['created_at'] as String));
  Supplement _supplement(Map<String, Object?> row) => Supplement(
      id: row['id'] as int,
      name: row['name'] as String,
      price: row['price'] as int);
  OrderSummary _order(Map<String, Object?> row) => OrderSummary(
      id: row['id'] as int,
      number: row['number'] as String,
      type: OrderType.values.byName(row['type'] as String),
      status: OrderStatus.values.byName(row['status'] as String),
      total: row['total'] as int,
      deliveryFee: row['delivery_fee'] as int,
      customerName: row['customer_name'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String));
  Future<List<ProductSize>> sizesFor(int productId) async {
    final db = await _database.database;
    return (await db.query('product_sizes',
            where: 'product_id = ?', whereArgs: [productId], orderBy: 'price'))
        .map((r) => ProductSize(
            id: r['id'] as int,
            productId: r['product_id'] as int,
            name: r['name'] as String,
            price: r['price'] as int))
        .toList();
  }

  Future<void> saveCategory({int? id, required String name}) async {
    final db = await _database.database;
    final data = {'name': name.trim(), 'color': 0xffd63b2f};
    if (id == null) {
      await db.insert('categories', data);
    } else {
      await db.update('categories', data, where: 'id = ?', whereArgs: [id]);
    }
    await refresh();
  }

  Future<void> deleteCategory(Category category) async {
    final db = await _database.database;
    final count = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM products WHERE category_id = ?',
            [category.id])) ??
        0;
    if (count > 0)
      throw StateError('Cette categorie contient encore des produits.');
    await db.delete('categories', where: 'id = ?', whereArgs: [category.id]);
    await refresh();
  }

  Future<void> saveProduct(
      {int? id,
      required int categoryId,
      required String name,
      required String description,
      required int price,
      required bool isPizza,
      required bool available}) async {
    final db = await _database.database;
    final data = {
      'category_id': categoryId,
      'name': name.trim(),
      'description': description.trim(),
      'price': price,
      'is_pizza': isPizza ? 1 : 0,
      'available': available ? 1 : 0,
      'created_at': DateTime.now().toIso8601String()
    };
    if (id == null) {
      final newId = await db.insert('products', data);
      if (isPizza) {
        for (final value in const [
          ('S', 0),
          ('M', 4000),
          ('L', 8000),
          ('XL', 14000)
        ]) {
          await db.insert('product_sizes', {
            'product_id': newId,
            'name': value.$1,
            'price': price + value.$2
          });
        }
      }
    } else {
      await db.update('products', data, where: 'id = ?', whereArgs: [id]);
    }
    await refresh();
  }

  Future<void> deleteProduct(Product product) async {
    final db = await _database.database;
    await db.delete('product_sizes',
        where: 'product_id = ?', whereArgs: [product.id]);
    await db.delete('products', where: 'id = ?', whereArgs: [product.id]);
    await refresh();
  }

  Future<void> toggleProduct(Product product) async {
    final db = await _database.database;
    await db.update('products', {'available': product.available ? 0 : 1},
        where: 'id = ?', whereArgs: [product.id]);
    await refresh();
  }

  void addToCart(CartItem item) {
    final index = cart.indexWhere((existing) =>
        existing.product.id == item.product.id &&
        existing.size?.id == item.size?.id &&
        _sameSupplements(existing.supplements, item.supplements));
    if (index >= 0) {
      cart[index].quantity += item.quantity;
    } else {
      cart.add(item);
    }
    notifyListeners();
  }

  bool _sameSupplements(List<Supplement> a, List<Supplement> b) =>
      a.length == b.length &&
      a.map((x) => x.id).toSet().containsAll(b.map((x) => x.id));
  void setQuantity(CartItem item, int quantity) {
    if (quantity <= 0) {
      cart.remove(item);
    } else {
      item.quantity = quantity;
    }
    notifyListeners();
  }

  void removeCartItem(CartItem item) {
    cart.remove(item);
    notifyListeners();
  }

  int get cartTotal => cart.fold(0, (total, item) => total + item.total);

  Future<void> placeOrder(
      {required OrderType type,
      String? customerName,
      String? phone,
      String? address,
      int deliveryFee = 0}) async {
    if (cart.isEmpty)
      throw StateError('Ajoutez au moins un article a la commande.');
    final db = await _database.database;
    final total = cartTotal + deliveryFee;
    final now = DateTime.now();
    await db.transaction((txn) async {
      final orderId = await txn.insert('orders', {
        'number': 'CMD-${now.millisecondsSinceEpoch.toString().substring(6)}',
        'type': type.name,
        'status': OrderStatus.pending.name,
        'total': total,
        'delivery_fee': deliveryFee,
        'customer_name': customerName,
        'customer_phone': phone,
        'delivery_address': address,
        'created_at': now.toIso8601String()
      });
      for (final item in cart) {
        final itemId = await txn.insert('order_items', {
          'order_id': orderId,
          'product_name': item.product.name,
          'size_name': item.size?.name,
          'unit_price': item.unitPrice,
          'quantity': item.quantity,
          'subtotal': item.total
        });
        for (final supplement in item.supplements) {
          await txn.insert('order_item_supplements', {
            'order_item_id': itemId,
            'name': supplement.name,
            'price': supplement.price
          });
        }
      }
    });
    cart.clear();
    await refresh();
  }

  Future<void> updateStatus(OrderSummary order, OrderStatus status) async {
    if (order.status.isFinal)
      throw StateError('Une commande finalisee ne peut plus etre modifiee.');
    final db = await _database.database;
    await db.update('orders', {'status': status.name},
        where: 'id = ?', whereArgs: [order.id]);
    await refresh();
  }

  Future<List<Payment>> paymentsFor(int orderId) async {
    final db = await _database.database;
    return (await db.query('payments',
            where: 'order_id = ?',
            whereArgs: [orderId],
            orderBy: 'created_at DESC'))
        .map((r) => Payment(
            id: r['id'] as int,
            orderId: r['order_id'] as int,
            amount: r['amount'] as int,
            method: PaymentMethod.values.byName(r['method'] as String),
            reference: r['reference'] as String?,
            createdAt: DateTime.parse(r['created_at'] as String)))
        .toList();
  }

  Future<int> paidFor(int orderId) async {
    final db = await _database.database;
    return Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COALESCE(SUM(amount), 0) FROM payments WHERE order_id = ?',
            [orderId])) ??
        0;
  }

  Future<List<Map<String, Object?>>> orderItemsFor(int orderId) async {
    final db = await _database.database;
    final rows = await db.query('order_items',
        where: 'order_id = ?', whereArgs: [orderId], orderBy: 'id');
    final result = <Map<String, Object?>>[];
    for (final row in rows) {
      final extras = await db.query('order_item_supplements',
          where: 'order_item_id = ?', whereArgs: [row['id']]);
      result.add({...row, 'supplements': extras});
    }
    return result;
  }

  Future<void> recordPayment(
      {required OrderSummary order,
      required int amount,
      required PaymentMethod method,
      String? reference}) async {
    final paid = await paidFor(order.id);
    if (amount <= 0 || amount > order.total - paid)
      throw StateError(
          'Le montant doit etre inferieur ou egal au solde restant.');
    final db = await _database.database;
    await db.insert('payments', {
      'order_id': order.id,
      'amount': amount,
      'method': method.name,
      'reference': reference?.trim(),
      'created_at': DateTime.now().toIso8601String()
    });
    notifyListeners();
  }
}
