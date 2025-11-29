import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart';

/// DatabaseHelper manages all database operations for the Food Ordering app
/// Implements singleton pattern to ensure single database instance
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  /// Get database instance, creates if not exists
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize database and create tables
  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'food_ordering.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  /// Create database tables and populate with initial food items
  Future<void> _onCreate(Database db, int version) async {
    // Create food_items table
    await db.execute('''
      CREATE TABLE food_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        cost REAL NOT NULL,
        category TEXT
      )
    ''');

    // Create order_plans table
    await db.execute('''
      CREATE TABLE order_plans(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        target_cost REAL NOT NULL,
        total_cost REAL NOT NULL
      )
    ''');

    // Create order_items junction table (links orders to food items)
    await db.execute('''
      CREATE TABLE order_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_plan_id INTEGER NOT NULL,
        food_item_id INTEGER NOT NULL,
        quantity INTEGER DEFAULT 1,
        FOREIGN KEY(order_plan_id) REFERENCES order_plans(id) ON DELETE CASCADE,
        FOREIGN KEY(food_item_id) REFERENCES food_items(id)
      )
    ''');

    // Insert initial 20+ food items
    await _insertInitialFoodItems(db);
  }

  /// Insert initial food items into database
  Future<void> _insertInitialFoodItems(Database db) async {
    List<Map<String, dynamic>> foodItems = [
      {'name': 'Margherita Pizza', 'cost': 12.99, 'category': 'Italian'},
      {'name': 'Cheeseburger', 'cost': 8.99, 'category': 'American'},
      {'name': 'Caesar Salad', 'cost': 7.99, 'category': 'Salads'},
      {'name': 'Sushi Roll', 'cost': 15.99, 'category': 'Japanese'},
      {'name': 'Pad Thai', 'cost': 11.99, 'category': 'Thai'},
      {'name': 'Chicken Tikka Masala', 'cost': 13.99, 'category': 'Indian'},
      {'name': 'Fish and Chips', 'cost': 14.99, 'category': 'British'},
      {'name': 'Tacos (3 pack)', 'cost': 9.99, 'category': 'Mexican'},
      {'name': 'Greek Gyro', 'cost': 10.99, 'category': 'Greek'},
      {'name': 'Pho Bowl', 'cost': 12.99, 'category': 'Vietnamese'},
      {'name': 'BBQ Ribs', 'cost': 18.99, 'category': 'American'},
      {'name': 'Pasta Carbonara', 'cost': 13.99, 'category': 'Italian'},
      {'name': 'Chicken Wings (12 pc)', 'cost': 11.99, 'category': 'American'},
      {'name': 'Ramen Bowl', 'cost': 13.99, 'category': 'Japanese'},
      {'name': 'Falafel Wrap', 'cost': 8.99, 'category': 'Middle Eastern'},
      {'name': 'Beef Burrito', 'cost': 10.99, 'category': 'Mexican'},
      {'name': 'Tom Yum Soup', 'cost': 9.99, 'category': 'Thai'},
      {'name': 'Butter Chicken', 'cost': 14.99, 'category': 'Indian'},
      {'name': 'Salmon Teriyaki', 'cost': 16.99, 'category': 'Japanese'},
      {'name': 'Pepperoni Pizza', 'cost': 13.99, 'category': 'Italian'},
      {'name': 'Club Sandwich', 'cost': 9.99, 'category': 'American'},
      {'name': 'Spring Rolls (6 pc)', 'cost': 6.99, 'category': 'Asian'},
    ];

    for (var item in foodItems) {
      await db.insert('food_items', item);
    }
  }

  // FOOD ITEMS OPERATIONS

  /// Get all food items from database
  Future<List<FoodItem>> getAllFoodItems() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('food_items', orderBy: 'name ASC');
    return List.generate(maps.length, (i) => FoodItem.fromMap(maps[i]));
  }

  /// Insert a new food item
  Future<int> insertFoodItem(FoodItem item) async {
    final db = await database;
    return await db.insert('food_items', item.toMap());
  }

  /// Update an existing food item
  Future<int> updateFoodItem(FoodItem item) async {
    final db = await database;
    return await db.update(
      'food_items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Delete a food item
  Future<int> deleteFoodItem(int id) async {
    final db = await database;
    return await db.delete(
      'food_items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ORDER PLANS OPERATIONS

  /// Save a new order plan with selected food items
  Future<int> saveOrderPlan(OrderPlan orderPlan, List<FoodItem> selectedItems) async {
    final db = await database;
    
    // Insert order plan
    int orderPlanId = await db.insert('order_plans', orderPlan.toMap());
    
    // Insert order items (junction table)
    for (var item in selectedItems) {
      await db.insert('order_items', {
        'order_plan_id': orderPlanId,
        'food_item_id': item.id,
        'quantity': 1,
      });
    }
    
    return orderPlanId;
  }

  /// Get order plan for a specific date
  Future<Map<String, dynamic>?> getOrderPlanByDate(String date) async {
    final db = await database;
    
    // Get order plan
    final List<Map<String, dynamic>> orderPlans = await db.query(
      'order_plans',
      where: 'date = ?',
      whereArgs: [date],
    );
    
    if (orderPlans.isEmpty) return null;
    
    var orderPlan = orderPlans.first;
    int orderPlanId = orderPlan['id'];
    
    // Get associated food items
    final List<Map<String, dynamic>> items = await db.rawQuery('''
      SELECT f.* FROM food_items f
      INNER JOIN order_items oi ON f.id = oi.food_item_id
      WHERE oi.order_plan_id = ?
    ''', [orderPlanId]);
    
    List<FoodItem> foodItems = List.generate(items.length, (i) => FoodItem.fromMap(items[i]));
    
    return {
      'orderPlan': OrderPlan.fromMap(orderPlan),
      'foodItems': foodItems,
    };
  }

  /// Get all order plans
  Future<List<OrderPlan>> getAllOrderPlans() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('order_plans', orderBy: 'date DESC');
    return List.generate(maps.length, (i) => OrderPlan.fromMap(maps[i]));
  }

  /// Update an order plan
  Future<int> updateOrderPlan(OrderPlan orderPlan, List<FoodItem> selectedItems) async {
    final db = await database;
    
    // Update order plan
    await db.update(
      'order_plans',
      orderPlan.toMap(),
      where: 'id = ?',
      whereArgs: [orderPlan.id],
    );
    
    // Delete old order items
    await db.delete(
      'order_items',
      where: 'order_plan_id = ?',
      whereArgs: [orderPlan.id],
    );
    
    // Insert new order items
    for (var item in selectedItems) {
      await db.insert('order_items', {
        'order_plan_id': orderPlan.id,
        'food_item_id': item.id,
        'quantity': 1,
      });
    }
    
    return orderPlan.id!;
  }

  /// Delete an order plan
  Future<int> deleteOrderPlan(int id) async {
    final db = await database;
    
    // Delete order items first
    await db.delete(
      'order_items',
      where: 'order_plan_id = ?',
      whereArgs: [id],
    );
    
    // Delete order plan
    return await db.delete(
      'order_plans',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Close database connection
  Future<void> close() async {
    final db = await database;
    db.close();
  }
}
