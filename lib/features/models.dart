enum OrderType { dineIn, takeaway, delivery }

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  ready,
  delivering,
  completed,
  cancelled
}

enum PaymentMethod { cash, mobileMoney, card }

extension Labels on OrderType {
  String get label => switch (this) {
        OrderType.dineIn => 'Sur place',
        OrderType.takeaway => 'A emporter',
        OrderType.delivery => 'Livraison'
      };
}

extension StatusLabels on OrderStatus {
  String get label => switch (this) {
        OrderStatus.pending => 'En attente',
        OrderStatus.confirmed => 'Confirmee',
        OrderStatus.preparing => 'En preparation',
        OrderStatus.ready => 'Prete',
        OrderStatus.delivering => 'En livraison',
        OrderStatus.completed => 'Terminee',
        OrderStatus.cancelled => 'Annulee'
      };
  bool get isFinal =>
      this == OrderStatus.completed || this == OrderStatus.cancelled;
}

extension PaymentLabels on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.cash => 'Especes',
        PaymentMethod.mobileMoney => 'Mobile Money',
        PaymentMethod.card => 'Carte bancaire'
      };
}

class Category {
  const Category(
      {required this.id, required this.name, this.color = 0xffd63b2f});
  final int id;
  final String name;
  final int color;
}

class Product {
  const Product(
      {required this.id,
      required this.categoryId,
      required this.name,
      required this.description,
      required this.price,
      required this.isPizza,
      required this.available,
      required this.createdAt});
  final int id, categoryId, price;
  final String name, description;
  final bool isPizza, available;
  final DateTime createdAt;
}

class ProductSize {
  const ProductSize(
      {required this.id,
      required this.productId,
      required this.name,
      required this.price});
  final int id, productId, price;
  final String name;
}

class Supplement {
  const Supplement({required this.id, required this.name, required this.price});
  final int id, price;
  final String name;
}

class CartItem {
  CartItem(
      {required this.product,
      this.size,
      required this.supplements,
      this.quantity = 1});
  final Product product;
  ProductSize? size;
  List<Supplement> supplements;
  int quantity;
  int get unitPrice =>
      (size?.price ?? product.price) +
      supplements.fold(0, (sum, item) => sum + item.price);
  int get total => unitPrice * quantity;
  CartItem copy() => CartItem(
      product: product,
      size: size,
      supplements: [...supplements],
      quantity: quantity);
}

class OrderSummary {
  const OrderSummary(
      {required this.id,
      required this.number,
      required this.type,
      required this.status,
      required this.total,
      required this.createdAt,
      this.customerName,
      this.deliveryFee = 0});
  final int id, total, deliveryFee;
  final String number;
  final OrderType type;
  final OrderStatus status;
  final DateTime createdAt;
  final String? customerName;
}

class Payment {
  const Payment(
      {required this.id,
      required this.orderId,
      required this.amount,
      required this.method,
      required this.createdAt,
      this.reference});
  final int id, orderId, amount;
  final PaymentMethod method;
  final DateTime createdAt;
  final String? reference;
}
