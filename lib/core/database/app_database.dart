import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  Database? _db;
  Future<Database> get database async => _db ??= await openDatabase(
      join(await getDatabasesPath(), 'pizza_manager.db'),
      version: 1,
      onCreate: _create);
  Future<void> _create(Database db, int version) async {
    await db.execute(
        'CREATE TABLE categories(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL UNIQUE, color INTEGER NOT NULL)');
    await db.execute(
        'CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT, category_id INTEGER NOT NULL, name TEXT NOT NULL, description TEXT NOT NULL, price INTEGER NOT NULL CHECK(price >= 0), is_pizza INTEGER NOT NULL, available INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL, FOREIGN KEY(category_id) REFERENCES categories(id))');
    await db.execute(
        'CREATE TABLE product_sizes(id INTEGER PRIMARY KEY AUTOINCREMENT, product_id INTEGER NOT NULL, name TEXT NOT NULL, price INTEGER NOT NULL CHECK(price >= 0), FOREIGN KEY(product_id) REFERENCES products(id))');
    await db.execute(
        'CREATE TABLE supplements(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL UNIQUE, price INTEGER NOT NULL CHECK(price >= 0))');
    await db.execute(
        'CREATE TABLE orders(id INTEGER PRIMARY KEY AUTOINCREMENT, number TEXT NOT NULL UNIQUE, type TEXT NOT NULL, status TEXT NOT NULL, total INTEGER NOT NULL, delivery_fee INTEGER NOT NULL DEFAULT 0, customer_name TEXT, customer_phone TEXT, delivery_address TEXT, created_at TEXT NOT NULL)');
    await db.execute(
        'CREATE TABLE order_items(id INTEGER PRIMARY KEY AUTOINCREMENT, order_id INTEGER NOT NULL, product_name TEXT NOT NULL, size_name TEXT, unit_price INTEGER NOT NULL, quantity INTEGER NOT NULL CHECK(quantity > 0), subtotal INTEGER NOT NULL, FOREIGN KEY(order_id) REFERENCES orders(id))');
    await db.execute(
        'CREATE TABLE order_item_supplements(id INTEGER PRIMARY KEY AUTOINCREMENT, order_item_id INTEGER NOT NULL, name TEXT NOT NULL, price INTEGER NOT NULL, FOREIGN KEY(order_item_id) REFERENCES order_items(id))');
    await db.execute(
        'CREATE TABLE payments(id INTEGER PRIMARY KEY AUTOINCREMENT, order_id INTEGER NOT NULL, amount INTEGER NOT NULL CHECK(amount > 0), method TEXT NOT NULL, reference TEXT, created_at TEXT NOT NULL, FOREIGN KEY(order_id) REFERENCES orders(id))');
    await _seed(db);
  }

  Future<void> _seed(Database db) async {
    final categories = [
      'Pizzas classiques',
      'Pizzas speciales',
      'Vegetariennes',
      'Boissons',
      'Desserts',
      'Accompagnements'
    ];
    for (var i = 0; i < categories.length; i++) {
      await db.insert('categories',
          {'name': categories[i], 'color': 0xffd63b2f + i * 0x000400});
    }
    final products = [
      [1, 'Margherita', 'Tomate, mozzarella et basilic', 12000, 1],
      [1, 'Reine', 'Jambon, champignons et mozzarella', 15000, 1],
      [1, '4 Fromages', 'Mozzarella, bleu, parmesan, emmental', 17000, 1],
      [1, 'Napolitaine', 'Anchois, olives et tomate', 15000, 1],
      [2, 'Pepperoni', 'Pepperoni epice et mozzarella', 18000, 1],
      [2, 'Poulet BBQ', 'Poulet grille, sauce BBQ et oignons', 19000, 1],
      [2, 'Boursin', 'Poulet, Boursin et roquette', 20000, 1],
      [2, 'Fruits de mer', 'Crevettes, calamars et ail', 22000, 1],
      [3, 'Veggie', 'Legumes grilles et mozzarella', 16000, 1],
      [3, 'Mushroom', 'Champignons, epinards et feta', 17000, 1],
      [3, 'Mediterraneenne', 'Olives, poivrons et artichauts', 17500, 1],
      [4, 'Coca-Cola 50cl', 'Boisson fraiche', 3000, 0],
      [4, 'Jus naturel', 'Mangue ou passion', 3500, 0],
      [5, 'Tiramisu', 'Dessert italien au mascarpone', 5000, 0],
      [6, 'Pain a l\'ail', 'Pain grille, ail et herbes', 4500, 0]
    ];
    for (final p in products) {
      final id = await db.insert('products', {
        'category_id': p[0],
        'name': p[1],
        'description': p[2],
        'price': p[3],
        'is_pizza': p[4],
        'available': 1,
        'created_at': DateTime.now().toIso8601String()
      });
      if (p[4] == 1) {
        for (final s in [
          ['S', p[3]],
          ['M', (p[3] as int) + 4000],
          ['L', (p[3] as int) + 8000],
          ['XL', (p[3] as int) + 14000]
        ]) {
          await db.insert(
              'product_sizes', {'product_id': id, 'name': s[0], 'price': s[1]});
        }
      }
    }
    for (final s in [
      ['Fromage supplementaire', 2000],
      ['Champignons', 1500],
      ['Olives', 1200],
      ['Jambon', 2500],
      ['Pepperoni', 2800],
      ['Poulet', 3000],
      ['Ananas', 1500],
      ['Piments', 500]
    ]) {
      await db.insert('supplements', {'name': s[0], 'price': s[1]});
    }
  }
}
