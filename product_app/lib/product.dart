class Product {
  final int? id;
  final String name;
  final String description;
  final double price;
  final int stock;

  Product({
    this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as int?,
        name: j['name'] ?? '',
        description: j['description'] ?? '',
        price: (j['price'] as num).toDouble(),
        stock: (j['stock'] as num).toInt(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'price': price,
        'stock': stock,
      };
}
