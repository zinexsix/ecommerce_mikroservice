class OrderItem {
  final int productId;
  final String productName;
  final double price;
  final int quantity;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
  });

  double get subtotal => price * quantity;

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        productId: j['product_id'] as int,
        productName: j['product_name'] ?? '',
        price: (j['price'] as num).toDouble(),
        quantity: (j['quantity'] as num).toInt(),
      );
}

class Order {
  final int id;
  final double total;
  final DateTime createdAt;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.total,
    required this.createdAt,
    required this.items,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as int,
        total: (j['total'] as num).toDouble(),
        createdAt: DateTime.parse(j['created_at']).toLocal(),
        items: ((j['items'] ?? []) as List)
            .map((e) => OrderItem.fromJson(e))
            .toList(),
      );
}