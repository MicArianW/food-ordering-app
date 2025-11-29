/// FoodItem model represents a food item in the menu
class FoodItem {
  final int? id;
  final String name;
  final double cost;
  final String? category;

  FoodItem({
    this.id,
    required this.name,
    required this.cost,
    this.category,
  });

  /// Convert FoodItem to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'cost': cost,
      'category': category,
    };
  }

  /// Create FoodItem from database Map
  factory FoodItem.fromMap(Map<String, dynamic> map) {
    return FoodItem(
      id: map['id'],
      name: map['name'],
      cost: map['cost'],
      category: map['category'],
    );
  }

  /// Create a copy of FoodItem with updated fields
  FoodItem copyWith({
    int? id,
    String? name,
    double? cost,
    String? category,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      cost: cost ?? this.cost,
      category: category ?? this.category,
    );
  }

  @override
  String toString() {
    return 'FoodItem{id: $id, name: $name, cost: \$$cost, category: $category}';
  }
}
