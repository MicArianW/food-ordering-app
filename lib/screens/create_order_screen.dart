import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/food_item.dart';
import '../models/order_plan.dart';

/// CreateOrderScreen allows users to create a new order plan
/// Users select date, target cost, and food items within budget
class CreateOrderScreen extends StatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final TextEditingController _targetCostController = TextEditingController();
  
  DateTime _selectedDate = DateTime.now();
  List<FoodItem> _allFoodItems = [];
  List<FoodItem> _selectedFoodItems = [];
  double _totalCost = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFoodItems();
  }

  /// Load all food items from database
  Future<void> _loadFoodItems() async {
    setState(() => _isLoading = true);
    final items = await _dbHelper.getAllFoodItems();
    setState(() {
      _allFoodItems = items;
      _isLoading = false;
    });
  }

  /// Calculate total cost of selected items
  void _calculateTotalCost() {
    double total = 0.0;
    for (var item in _selectedFoodItems) {
      total += item.cost;
    }
    setState(() {
      _totalCost = total;
    });
  }

  /// Toggle food item selection
  void _toggleFoodItem(FoodItem item) {
    setState(() {
      if (_selectedFoodItems.contains(item)) {
        _selectedFoodItems.remove(item);
      } else {
        // Check if adding this item exceeds target cost
        double targetCost = double.tryParse(_targetCostController.text) ?? 0.0;
        if (targetCost > 0 && (_totalCost + item.cost) > targetCost) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Adding ${item.name} would exceed your target cost!'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        _selectedFoodItems.add(item);
      }
      _calculateTotalCost();
    });
  }

  /// Show date picker dialog
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  /// Save order plan to database
  Future<void> _saveOrderPlan() async {
    // Validate inputs
    if (_targetCostController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a target cost'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedFoodItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one food item'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    double targetCost = double.parse(_targetCostController.text);

    // Create order plan
    OrderPlan orderPlan = OrderPlan(
      date: DateFormat('yyyy-MM-dd').format(_selectedDate),
      targetCost: targetCost,
      totalCost: _totalCost,
    );

    try {
      await _dbHelper.saveOrderPlan(orderPlan, _selectedFoodItems);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order plan saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Reset form
        setState(() {
          _selectedFoodItems.clear();
          _targetCostController.clear();
          _totalCost = 0.0;
          _selectedDate = DateTime.now();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving order plan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Order Plan'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Top section with date, target cost, and summary
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.grey[100],
                  child: Column(
                    children: [
                      // Date selector
                      InkWell(
                        onTap: _selectDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Date',
                            prefixIcon: Icon(Icons.calendar_today, color: Colors.black),
                          ),
                          child: Text(
                            DateFormat('MMMM dd, yyyy').format(_selectedDate),
                            style: const TextStyle(fontSize: 16, color: Colors.black),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // Target cost input
                      TextField(
                        controller: _targetCostController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.black),
                        decoration: const InputDecoration(
                          labelText: 'Target Cost Per Day',
                          prefixIcon: Icon(Icons.attach_money, color: Colors.green),
                          hintText: 'Enter your budget',
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // Cost summary
                      Card(
                        color: _totalCost > (double.tryParse(_targetCostController.text) ?? double.infinity)
                            ? Colors.red[50]
                            : Colors.green[50],
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Selected Items',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text('${_selectedFoodItems.length} items'),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text(
                                    'Total Cost',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    '\$${_totalCost.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: _totalCost > (double.tryParse(_targetCostController.text) ?? double.infinity)
                                          ? Colors.red
                                          : Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Food items list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _allFoodItems.length,
                    itemBuilder: (context, index) {
                      final item = _allFoodItems[index];
                      final isSelected = _selectedFoodItems.contains(item);
                      
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        child: CheckboxListTile(
                          value: isSelected,
                          onChanged: (bool? value) {
                            _toggleFoodItem(item);
                          },
                          activeColor: Colors.white,
                          checkColor: Colors.green,
                          side: const BorderSide(color: Colors.grey, width: 2),
                          title: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(item.category ?? 'Uncategorized'),
                          secondary: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green[100],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '\$${item.cost.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveOrderPlan,
        icon: const Icon(Icons.save),
        label: const Text('Save Order Plan'),
      ),
    );
  }

  @override
  void dispose() {
    _targetCostController.dispose();
    super.dispose();
  }
}
