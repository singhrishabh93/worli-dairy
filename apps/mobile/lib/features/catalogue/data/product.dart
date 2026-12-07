/// A catalogue product. Matches the Prisma Product model (price in paise).
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.unitLabel,
    required this.pricePaise,
    required this.category,
    required this.active,
  });

  final String id;
  final String name;
  final String unitLabel;
  final int pricePaise;
  final String category; // MILK, CURD, PANEER, GHEE, BUTTER, OTHER
  final bool active;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        name: json['name'] as String,
        unitLabel: json['unitLabel'] as String? ?? '',
        pricePaise: (json['pricePaise'] as num).toInt(),
        category: json['category'] as String? ?? 'OTHER',
        active: json['active'] as bool? ?? true,
      );
}
