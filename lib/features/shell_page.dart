import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';
import 'app_state.dart';
import 'models.dart';

class ShellPage extends StatefulWidget {
  const ShellPage({super.key});
  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int page = 0;
  final tabs = const [
    Dashboard(),
    Products(),
    OrderMaker(),
    Orders(),
    Payments(),
    Reports()
  ];
  final destinations = const [
    NavigationDestination(
        icon: Icon(Icons.dashboard_outlined), label: 'Accueil'),
    NavigationDestination(
        icon: Icon(Icons.menu_book_outlined), label: 'Produits'),
    NavigationDestination(
        icon: Icon(Icons.add_shopping_cart_outlined), label: 'Commander'),
    NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined), label: 'Commandes'),
    NavigationDestination(
        icon: Icon(Icons.payments_outlined), label: 'Paiements'),
    NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'Stats')
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(child: tabs[page]),
      bottomNavigationBar: NavigationBar(
          selectedIndex: page,
          onDestinationSelected: (i) => setState(() => page = i),
          destinations: destinations));
}

class Base extends StatelessWidget {
  const Base(
      {super.key, required this.title, required this.child, this.actions});
  final String title;
  final Widget child;
  final List<Widget>? actions;
  @override
  Widget build(BuildContext context) => Column(children: [
        AppBar(title: Text(title), actions: actions),
        Expanded(
            child: Padding(padding: const EdgeInsets.all(16), child: child))
      ]);
}

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final total = s.orders
        .where((o) => o.status != OrderStatus.cancelled)
        .fold(0, (v, o) => v + o.total);
    return Base(
        title: 'Tableau de bord',
        child: ListView(children: [
          Wrap(spacing: 12, runSpacing: 12, children: [
            metric('CA total', cdf(total), Icons.account_balance_wallet),
            metric('Commandes', '${s.orders.length}', Icons.receipt_long),
            metric(
                'En attente',
                '${s.orders.where((o) => o.status == OrderStatus.pending).length}',
                Icons.schedule)
          ]),
          const SizedBox(height: 20),
          Text('Dernieres commandes',
              style: Theme.of(context).textTheme.titleLarge),
          ...s.orders.take(5).map((o) => OrderTile(o))
        ]));
  }
}

Widget metric(String label, String value, IconData icon) => SizedBox(
    width: 210,
    child: Card(
        child: ListTile(
            leading: Icon(icon, color: AppTheme.tomato),
            title: Text(label),
            subtitle: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 18)))));

class Products extends StatelessWidget {
  const Products({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Base(
        title: 'Produits',
        actions: [
          IconButton(
              onPressed: () => manageCategories(context),
              icon: const Icon(Icons.category_outlined)),
          IconButton(
              onPressed: () => addProduct(context), icon: const Icon(Icons.add))
        ],
        child: ListView(
            children: s.products
                .map((p) => Card(
                    child: ListTile(
                        leading: Icon(
                            p.isPizza ? Icons.local_pizza : Icons.fastfood,
                            color: AppTheme.tomato),
                        title: Text(p.name),
                        subtitle: Text('${p.description}\n${cdf(p.price)}'),
                        isThreeLine: true,
                        trailing: Switch(
                            value: p.available,
                            onChanged: (_) => s.toggleProduct(p)),
                        onTap: () => editProduct(context, p))))
                .toList()));
  }
}

class OrderMaker extends StatelessWidget {
  const OrderMaker({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Base(
        title: 'Nouvelle commande',
        child: Column(children: [
          Expanded(
              child: ListView(
                  children: s.products
                      .where((p) => p.available)
                      .map((p) => Card(
                          child: ListTile(
                              leading: Icon(p.isPizza
                                  ? Icons.local_pizza
                                  : Icons.fastfood),
                              title: Text(p.name),
                              subtitle: Text(cdf(p.price)),
                              trailing: const Icon(Icons.add_circle),
                              onTap: () => addCart(context, p))))
                      .toList())),
          const SizedBox(height: 8),
          SizedBox(
              height: 210,
              child: CartPanel(onCheckout: () => checkout(context)))
        ]));
  }
}

class CartPanel extends StatelessWidget {
  const CartPanel({super.key, required this.onCheckout});
  final VoidCallback onCheckout;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(children: [
              Text('Panier (${s.cart.length})',
                  style: Theme.of(context).textTheme.titleMedium),
              Expanded(
                  child: ListView(
                      children: s.cart
                          .map((i) => ListTile(
                              dense: true,
                              title: Text(i.product.name),
                              subtitle: Text(cdf(i.total)),
                              trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                        onPressed: () =>
                                            s.setQuantity(i, i.quantity - 1),
                                        icon: const Icon(Icons.remove)),
                                    Text('${i.quantity}'),
                                    IconButton(
                                        onPressed: () =>
                                            s.setQuantity(i, i.quantity + 1),
                                        icon: const Icon(Icons.add))
                                  ])))
                          .toList())),
              Row(children: [
                const Text('Total'),
                const Spacer(),
                Text(cdf(s.cartTotal))
              ]),
              FilledButton(
                  onPressed: s.cart.isEmpty ? null : onCheckout,
                  child: const Text('Valider'))
            ])));
  }
}

class Orders extends StatelessWidget {
  const Orders({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Base(
        title: 'Commandes',
        child: ListView(
            children:
                s.orders.map((o) => OrderTile(o, interactive: true)).toList()));
  }
}

class OrderTile extends StatelessWidget {
  const OrderTile(this.order, {super.key, this.interactive = false});
  final OrderSummary order;
  final bool interactive;
  @override
  Widget build(BuildContext context) => Card(
      child: ListTile(
          leading: const Icon(Icons.receipt_long),
          title: Text(order.number),
          subtitle: Text('${order.type.label} - ${order.status.label}'),
          trailing: Text(cdf(order.total)),
          onTap: interactive ? () => orderDetails(context, order) : null));
}

class Payments extends StatelessWidget {
  const Payments({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Base(
        title: 'Paiements',
        child: ListView(
            children: s.orders
                .map((o) => FutureBuilder<int>(
                    future: s.paidFor(o.id),
                    builder: (context, snap) {
                      final paid = snap.data ?? 0;
                      return Card(
                          child: ListTile(
                              title: Text(o.number),
                              subtitle: Text('${cdf(paid)} / ${cdf(o.total)}'),
                              trailing: paid >= o.total
                                  ? const Chip(label: Text('Solde'))
                                  : FilledButton(
                                      onPressed: () => pay(context, o),
                                      child: const Text('Encaisser'))));
                    }))
                .toList()));
  }
}

class Reports extends StatelessWidget {
  const Reports({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final total = s.orders
        .where((o) => o.status != OrderStatus.cancelled)
        .fold(0, (v, o) => v + o.total);
    return Base(
        title: 'Statistiques',
        child: ListView(children: [
          metric('Chiffre d affaires', cdf(total), Icons.insights),
          metric(
              'Sur place',
              '${s.orders.where((o) => o.type == OrderType.dineIn).length}',
              Icons.table_restaurant),
          metric(
              'A emporter',
              '${s.orders.where((o) => o.type == OrderType.takeaway).length}',
              Icons.shopping_bag),
          metric(
              'Livraisons',
              '${s.orders.where((o) => o.type == OrderType.delivery).length}',
              Icons.delivery_dining)
        ]));
  }
}

Future<void> addCart(BuildContext context, Product p) async {
  final s = context.read<AppState>();
  final sizes = p.isPizza ? await s.sizesFor(p.id) : <ProductSize>[];
  if (!context.mounted) return;
  ProductSize? selectedSize = sizes.isEmpty ? null : sizes.first;
  final selectedSupplements = <Supplement>{};
  await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
          builder: (context, setModal) => Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
              child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(p.name, style: Theme.of(context).textTheme.headlineSmall),
                Text(p.description),
                if (sizes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Taille',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                  Wrap(
                      spacing: 8,
                      children: sizes
                          .map((size) => ChoiceChip(
                              label: Text('${size.name} - ${cdf(size.price)}'),
                              selected: selectedSize?.id == size.id,
                              onSelected: (_) =>
                                  setModal(() => selectedSize = size)))
                          .toList())
                ],
                if (p.isPizza) ...[
                  const SizedBox(height: 12),
                  const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Supplements',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                  ...s.supplements.map((extra) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(extra.name),
                      subtitle: Text(cdf(extra.price)),
                      value: selectedSupplements.contains(extra),
                      onChanged: (checked) => setModal(() => checked == true
                          ? selectedSupplements.add(extra)
                          : selectedSupplements.remove(extra))))
                ],
                const SizedBox(height: 8),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: () {
                          s.addToCart(CartItem(
                              product: p,
                              size: selectedSize,
                              supplements: selectedSupplements.toList()));
                          Navigator.pop(context);
                        },
                        child: Text(
                            'Ajouter - ${cdf((selectedSize?.price ?? p.price) + selectedSupplements.fold(0, (sum, extra) => sum + extra.price))}')))
              ])))));
}

Future<void> checkout(BuildContext context) async {
  final s = context.read<AppState>();
  var type = OrderType.takeaway;
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final fee = TextEditingController(text: '0');
  await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
          builder: (context, set) => AlertDialog(
                  title: const Text('Type de commande'),
                  content: Column(mainAxisSize: MainAxisSize.min, children: [
                    DropdownButton<OrderType>(
                        value: type,
                        isExpanded: true,
                        items: OrderType.values
                            .map((e) => DropdownMenuItem(
                                value: e, child: Text(e.label)))
                            .toList(),
                        onChanged: (v) => set(() => type = v!)),
                    if (type == OrderType.delivery) ...[
                      TextField(
                          controller: name,
                          decoration:
                              const InputDecoration(labelText: 'Client')),
                      TextField(
                          controller: phone,
                          decoration:
                              const InputDecoration(labelText: 'Telephone')),
                      TextField(
                          controller: address,
                          decoration:
                              const InputDecoration(labelText: 'Adresse')),
                      TextField(
                          controller: fee,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Frais CDF'))
                    ]
                  ]),
                  actions: [
                    FilledButton(
                        onPressed: () async {
                          await s.placeOrder(
                              type: type,
                              customerName: name.text,
                              phone: phone.text,
                              address: address.text,
                              deliveryFee: int.tryParse(fee.text) ?? 0);
                          if (context.mounted) Navigator.pop(context);
                        },
                        child: const Text('Confirmer'))
                  ])));
}

Future<void> changeStatus(BuildContext context, OrderSummary order) async {
  final s = context.read<AppState>();
  await showModalBottomSheet(
      context: context,
      builder: (context) => ListView(
          shrinkWrap: true,
          children: OrderStatus.values
              .map((status) => ListTile(
                  title: Text(status.label),
                  onTap: order.status.isFinal
                      ? null
                      : () async {
                          await s.updateStatus(order, status);
                          if (context.mounted) Navigator.pop(context);
                        }))
              .toList()));
}

Future<void> orderDetails(BuildContext context, OrderSummary order) async {
  final s = context.read<AppState>();
  final items = await s.orderItemsFor(order.id);
  final payments = await s.paymentsFor(order.id);
  if (!context.mounted) return;
  await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: .75,
          builder: (context, scroll) => ListView(
                  controller: scroll,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(order.number,
                        style: Theme.of(context).textTheme.headlineSmall),
                    Text('${order.type.label} - ${order.status.label}'),
                    const Divider(),
                    const Text('Articles',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    ...items.map((item) {
                      final extras =
                          item['supplements'] as List<Map<String, Object?>>;
                      return ListTile(
                          title: Text(
                              '${item['quantity']} x ${item['product_name']}'),
                          subtitle: Text(
                              '${item['size_name'] ?? ''}${extras.isEmpty ? '' : ' + ${extras.map((e) => e['name']).join(', ')}'}'),
                          trailing: Text(cdf(item['subtotal'] as int)));
                    }),
                    const Divider(),
                    const Text('Paiements',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    if (payments.isEmpty)
                      const ListTile(title: Text('Aucun paiement enregistre')),
                    ...payments.map((payment) => ListTile(
                        title: Text(payment.method.label),
                        subtitle: Text(payment.reference ?? ''),
                        trailing: Text(cdf(payment.amount)))),
                    const Divider(),
                    Text('Total: ${cdf(order.total)}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          changeStatus(context, order);
                        },
                        icon: const Icon(Icons.sync),
                        label: const Text('Changer le statut'))
                  ])));
}

Future<void> pay(BuildContext context, OrderSummary order) async {
  final s = context.read<AppState>();
  final input = TextEditingController();
  await showDialog(
      context: context,
      builder: (context) => AlertDialog(
              title: Text('Paiement ${order.number}'),
              content: TextField(
                  controller: input,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Montant CDF')),
              actions: [
                FilledButton(
                    onPressed: () async {
                      await s.recordPayment(
                          order: order,
                          amount: int.tryParse(input.text) ?? 0,
                          method: PaymentMethod.cash);
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Enregistrer'))
              ]));
}

Future<void> addProduct(BuildContext context) async {
  final s = context.read<AppState>();
  final name = TextEditingController();
  final price = TextEditingController();
  await showDialog(
      context: context,
      builder: (context) => AlertDialog(
              title: const Text('Nouveau produit'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nom')),
                TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Prix CDF'))
              ]),
              actions: [
                FilledButton(
                    onPressed: () async {
                      await s.saveProduct(
                          categoryId: s.categories.first.id,
                          name: name.text,
                          description: 'Produit du menu',
                          price: int.tryParse(price.text) ?? 0,
                          isPizza: true,
                          available: true);
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Ajouter'))
              ]));
}

Future<void> editProduct(BuildContext context, Product product) async {
  final s = context.read<AppState>();
  final name = TextEditingController(text: product.name);
  final description = TextEditingController(text: product.description);
  final price = TextEditingController(text: '${product.price}');
  var category = product.categoryId;
  var pizza = product.isPizza;
  var available = product.available;
  await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
          builder: (context, setModal) => AlertDialog(
                  title: Text('Modifier ${product.name}'),
                  content: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextField(
                        controller: name,
                        decoration: const InputDecoration(labelText: 'Nom')),
                    TextField(
                        controller: description,
                        decoration:
                            const InputDecoration(labelText: 'Description')),
                    TextField(
                        controller: price,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Prix CDF')),
                    DropdownButtonFormField<int>(
                        value: category,
                        items: s.categories
                            .map((c) => DropdownMenuItem(
                                value: c.id, child: Text(c.name)))
                            .toList(),
                        onChanged: (v) => setModal(() => category = v!)),
                    SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Pizza'),
                        value: pizza,
                        onChanged: (v) => setModal(() => pizza = v)),
                    SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Disponible'),
                        value: available,
                        onChanged: (v) => setModal(() => available = v))
                  ])),
                  actions: [
                    TextButton(
                        onPressed: () async {
                          await s.deleteProduct(product);
                          if (context.mounted) Navigator.pop(context);
                        },
                        child: const Text('Supprimer')),
                    FilledButton(
                        onPressed: () async {
                          await s.saveProduct(
                              id: product.id,
                              categoryId: category,
                              name: name.text,
                              description: description.text,
                              price: int.tryParse(price.text) ?? 0,
                              isPizza: pizza,
                              available: available);
                          if (context.mounted) Navigator.pop(context);
                        },
                        child: const Text('Enregistrer'))
                  ])));
}

Future<void> manageCategories(BuildContext context) async {
  final s = context.read<AppState>();
  final name = TextEditingController();
  await showDialog(
      context: context,
      builder: (context) => AlertDialog(
              title: const Text('Categories'),
              content: SizedBox(
                  width: 360,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ...s.categories.map((c) => ListTile(
                        title: Text(c.name),
                        trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              try {
                                await s.deleteCategory(c);
                                if (context.mounted) Navigator.pop(context);
                              } on StateError catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.message)));
                              }
                            }))),
                    TextField(
                        controller: name,
                        decoration: const InputDecoration(
                            labelText: 'Nouvelle categorie'))
                  ])),
              actions: [
                FilledButton(
                    onPressed: () async {
                      if (name.text.trim().isEmpty) return;
                      await s.saveCategory(name: name.text);
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Ajouter'))
              ]));
}
