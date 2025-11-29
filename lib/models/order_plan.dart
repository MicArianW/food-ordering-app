/// OrderPlan model represents a daily food order plan
class OrderPlan {
  final int? id;
  final String date;
  final double targetCost;
  final double totalCost;

  OrderPlan({
    this.id,
    required this.date,
    required this.targetCost,
    required this.totalCost,
  });

  /// Convert OrderPlan to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'target_cost': targetCost,
      'total_cost': totalCost,
    };
  }

  /// Create OrderPlan from database Map
  factory OrderPlan.fromMap(Map<String, dynamic> map) {
    return OrderPlan(
      id: map['id'],
      date: map['date'],
      targetCost: map['target_cost'],
      totalCost: map['total_cost'],
    );
  }

  /// Create a copy of OrderPlan with updated fields
  OrderPlan copyWith({
    int? id,
    String? date,
    double? targetCost,
    double? totalCost,
  }) {
    return OrderPlan(
      id: id ?? this.id,
      date: date ?? this.date,
      targetCost: targetCost ?? this.targetCost,
      totalCost: totalCost ?? this.totalCost,
    );
  }

  @override
  String toString() {
    return 'OrderPlan{id: $id, date: $date, targetCost: \$$targetCost, totalCost: \$$totalCost}';
  }
}
